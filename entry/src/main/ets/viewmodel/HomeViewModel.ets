import { GoodsModel, GoodsPage } from '../model/GoodsModel'
import { CategoryModel } from '../model/CategoryModel'
import { SwiperModel } from '../model/SwiperModel'
import { HomeRepository } from '../repository/HomeRepository'
import { getAccessToken } from '../common/ApiConfig'

/**
 * 首页视图模型
 *
 * 集中管理首页（轮播图、分类、商品瀑布流）与商品详情页的共享状态，
 * 数据由 HomeRepository 提供（网络接口）。
 *
 * 分页约定（对齐后端 /shop/home/feed 的 seed 机制）：
 * - 首屏 / 下拉刷新：生成随机 seed，请求第 1 页
 * - 上滑加载更多：沿用同一个 seed，page 递增
 * - 只有刷新才重新生成 seed（换一批商品）
 */
@ObservedV2
export class HomeViewModel {
  private static readonly PAGE_SIZE: number = 10 // 后端默认分页大小

  @Trace goods: GoodsModel[] = []
  @Trace categories: CategoryModel[] = []
  @Trace banner: SwiperModel[] = []
  // 瀑布流分页状态（仿 FeedViewModel 范式）
  @Trace page: number = 1 // 当前已加载页码
  @Trace hasMore: boolean = true // 是否还有下一页
  @Trace loading: boolean = false // 首屏/下拉刷新中（防重入）
  @Trace loadingMore: boolean = false // 上滑加载更多中
  @Trace errorMsg: string = '' // 最近一次错误信息（View 用它 toast）

  // 1.全局统一持有的路由栈
  public pageStack: NavPathStack = new NavPathStack()
  // 2.商品详情页专用状态，存储当前点进来的商品数据
  @Trace currentGoods: GoodsModel | null = null

  // 当前乱序种子：刷新时重新生成，翻页沿用（见类注释约定）
  private seed: string = ''

  constructor() {
    // 开屏登录态校验：无本地令牌时不自动拉取首页数据
    // （首页接口需登录，无 token 请求必然 401，由开屏校验直接引导去登录页，
    //  避免未登录时发起网络请求触发会话过期处理器再跳一次登录页）
    if (getAccessToken() !== '') {
      this.loadFirstPage()
    }
  }

  // 首屏 / 下拉刷新：重新生成 seed，并行拉取轮播图、分类、瀑布流第 1 页
  loadFirstPage(): void {
    if (this.loading) {
      return
    }
    this.loading = true
    this.errorMsg = ''
    // 刷新才换 seed：整体打乱推荐商品
    this.seed = `${Date.now()}`

    // 轮播图（独立请求，失败不影响商品/分类）
    HomeRepository.getBanners().then((banners: SwiperModel[]) => {
      this.banner = banners
    }).catch((err: Error) => {
      this.errorMsg = err.message
    })

    // 分类（独立请求，失败不影响商品/轮播图）
    HomeRepository.getCategories().then((categories: CategoryModel[]) => {
      this.categories = categories
    }).catch((err: Error) => {
      this.errorMsg = err.message
    })

    // 瀑布流第 1 页（loading 以它为准）
    HomeRepository.getHomeFeed(1, HomeViewModel.PAGE_SIZE, this.seed)
      .then((goodsPage: GoodsPage) => {
        this.goods = goodsPage.items
        this.page = goodsPage.page
        this.hasMore = goodsPage.hasMore
      }).catch((err: Error) => {
        this.errorMsg = err.message
      }).finally(() => {
        this.loading = false
      })
  }

  // 上滑加载更多：沿用同一 seed，防重入 + hasMore 兜底
  loadMore(): void {
    if (!this.hasMore || this.loading || this.loadingMore) {
      return
    }
    this.loadingMore = true
    HomeRepository.getHomeFeed(this.page + 1, HomeViewModel.PAGE_SIZE, this.seed)
      .then((goodsPage: GoodsPage) => {
        this.goods = this.goods.concat(goodsPage.items) // 追加，勿覆盖
        this.page = goodsPage.page
        this.hasMore = goodsPage.hasMore
      }).catch((err: Error) => {
        this.errorMsg = err.message
      }).finally(() => {
        this.loadingMore = false
      })
  }

  // 3.根据 ID 查找商品（写入详情页专用状态）
  findGoodsById(id: number): void {
    const result = this.goods.find(item => item.id === id)
    if (result) {
      this.currentGoods = result
    } else {
      this.currentGoods = null
    }
  }

  // 商品详情兜底：列表找不到时从服务端拉取单个商品（6.5，浏览量 +1）
  loadGoodsDetail(id: number): Promise<GoodsModel> {
    return HomeRepository.getProductDetail(id).then((goods: GoodsModel) => {
      this.currentGoods = goods
      return goods
    })
  }

  /**
   * 清空内存数据（登出 / 会话过期时调用，服务端数据不动，下次登录重新拉取）
   * 避免换账号后首页残留上一账号的轮播/分类/商品列表
   */
  clear(): void {
    this.goods = []
    this.categories = []
    this.banner = []
    this.currentGoods = null
    this.page = 1
    this.hasMore = true
    this.loading = false
    this.loadingMore = false
    this.seed = ''
    this.errorMsg = ''
  }
}
