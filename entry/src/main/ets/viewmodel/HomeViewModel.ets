import { GoodsModel } from '../model/GoodsModel'
import { CategoryModel } from '../model/CategoryModel'
import { SwiperModel } from '../model/SwiperModel'
import { HomeRepository } from '../repository/HomeRepository'

/**
 * 首页视图模型
 *
 * 集中管理首页（商品、分类、轮播）与商品详情页的共享状态，
 * 数据由 HomeRepository 提供，当前为本地模拟数据。
 */
@ObservedV2
export class HomeViewModel {
  @Trace goods: GoodsModel[] = []
  @Trace categories: CategoryModel[] = []
  @Trace banner: SwiperModel[] = []
  // 1.全局统一持有的路由栈
  public pageStack: NavPathStack = new NavPathStack()
  // 2.专门给“唯一详情页”准备的状态，用来存储当前点进来的商品详情数据
  // 初始值可以给一个空对象或 null
  @Trace currentGoods: GoodsModel | null = null

  private repository: HomeRepository = new HomeRepository()

  constructor() {
    this.loadData()
  }

  // 从数据仓库加载首页数据
  public loadData(): void {
    this.goods = this.repository.fetchGoods()
    this.categories = this.repository.fetchCategories()
    this.banner = this.repository.fetchBanners()
  }

  // 3.根据 ID 查找商品的业务方法
  public findGoodsById(id: number) {
    // 在你已经写好的 goods 数组中动态查找
    const result = this.goods.find(item => item.id === id)
    if (result) {
      this.currentGoods = result // 找到了就赋给详情页专用的追踪变量
    } else {
      this.currentGoods = null
    }
  }
}
