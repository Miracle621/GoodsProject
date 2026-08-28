import { GoodsModel, GoodsPage, GoodsSpec, GoodsTag } from '../model/GoodsModel'
import { CategoryModel } from '../model/CategoryModel'
import { SwiperModel } from '../model/SwiperModel'
import { httpClient } from '../common/HttpClient'
import { BASE_URL } from '../common/ApiConfig'
import { http } from '@kit.NetworkKit'

/**
 * 首页数据仓库
 *
 * 数据访问层：统一提供首页所需的轮播图、商品瀑布流、分类数据源，
 * 全部走 httpClient.authRequest（自动携带 token、401 自动刷新、滑动续期）。
 * 各方法返回 Promise，snake_case 响应在解析器中映射为模型的 camelCase 字段。
 */
export class HomeRepository {
  // 分类图标符号池：服务端分类接口只返回 {id, name}，无图标，
  // 客户端按数组下标取符号兜底展示（顺序由系统预置，稳定）
  static readonly CATEGORY_ICONS: Resource[] = [
    $r('sys.symbol.star_fill'), $r('sys.symbol.display'), $r('sys.symbol.bag_fill'),
    $r('sys.symbol.leaf_fill'), $r('sys.symbol.shoe'), $r('sys.symbol.sofa_fill'),
    $r('sys.symbol.fork_knife_fill'), $r('sys.symbol.ticket_fill')
  ]

  // GET /shop/home/banners —— 首页轮播图（每次随机 5 张，data 为数组，无分页）
  static getBanners(): Promise<SwiperModel[]> {
    return new Promise((res, rej) => {
      httpClient.authRequest(
        `${BASE_URL}/shop/home/banners`,
        {
          method: http.RequestMethod.GET,
          header: { 'Content-type': 'application/json' }
        }
      ).then((response: http.HttpResponse) => {
        const root: object = JSON.parse(response.result as string)
        const code: number = HomeRepository.readNumber(root, 'code')
        const errormsg: string = HomeRepository.readString(root, 'message')

        if (code === 0) {
          const data = (root as Record<string, object>)['data']
          if (Array.isArray(data)) {
            // data 为轮播图对象数组，逐项解析
            const arr = data as Array<object>
            const result: SwiperModel[] = []
            for (const item of arr) {
              result.push(HomeRepository.parseSwiper(item as object))
            }
            res(result)
          } else {
            // 非数组兜底，返回空列表
            res([])
          }
        } else {
          rej(new Error(errormsg))
        }
      }).catch((err: Error) => {
        console.error(`[Home] getBanners failed: ${err.message}`)
        rej(new Error('网络异常，请稍后重试'))
      })
    })
  }

  // GET /shop/home/feed?page=&size=&seed= —— 首页瀑布流（商品推荐）
  // seed 由 ViewModel 传入：刷新换新 seed 整体打乱，翻页沿用同一 seed 不重复
  static getHomeFeed(page: number, size: number, seed: string): Promise<GoodsPage> {
    return new Promise((res, rej) => {
      httpClient.authRequest(
        `${BASE_URL}/shop/home/feed?page=${page}&size=${size}&seed=${seed}`,
        {
          method: http.RequestMethod.GET,
          header: { 'Content-type': 'application/json' }
        }
      ).then((response: http.HttpResponse) => {
        const root: object = JSON.parse(response.result as string)
        const code: number = HomeRepository.readNumber(root, 'code')
        const errormsg: string = HomeRepository.readString(root, 'message')

        if (code === 0) {
          // data 为统一分页结构，解析成 GoodsPage（items 逐项为商品对象）
          const data = (root as Record<string, object>)['data'] as object
          res(HomeRepository.parseGoodsPage(data))
        } else {
          rej(new Error(errormsg))
        }
      }).catch((err: Error) => {
        console.error(`[Home] getHomeFeed failed: ${err.message}`)
        rej(new Error('网络异常，请稍后重试'))
      })
    })
  }

  // GET /shop/categories —— 商品分类（data 为数组 [{id, name}]）
  static getCategories(): Promise<CategoryModel[]> {
    return new Promise((res, rej) => {
      httpClient.authRequest(
        `${BASE_URL}/shop/categories`,
        {
          method: http.RequestMethod.GET,
          header: { 'Content-type': 'application/json' }
        }
      ).then((response: http.HttpResponse) => {
        const root: object = JSON.parse(response.result as string)
        const code: number = HomeRepository.readNumber(root, 'code')
        const errormsg: string = HomeRepository.readString(root, 'message')

        if (code === 0) {
          const data = (root as Record<string, object>)['data']
          if (Array.isArray(data)) {
            const arr = data as Array<object>
            const result: CategoryModel[] = []
            for (let i = 0; i < arr.length; i++) {
              // 下标 i 用于从图标符号池中按顺序取图标
              result.push(HomeRepository.parseCategory(arr[i] as object, i))
            }
            res(result)
          } else {
            // 非数组兜底，返回空列表
            res([])
          }
        } else {
          rej(new Error(errormsg))
        }
      }).catch((err: Error) => {
        console.error(`[Home] getCategories failed: ${err.message}`)
        rej(new Error('网络异常，请稍后重试'))
      })
    })
  }
// GET /shop/products?category_id=&page=&size=&sort= —— 分类页商品浏览
  // categoryId 传 0 或负数时查全部；sort 支持 newest/sales/price_asc/price_desc
  static getProductsByCategory(categoryId: number, page: number, size: number,
    sort: string = 'newest'): Promise<GoodsPage> {
    const query: string = `page=${page}&size=${size}&sort=${sort}${categoryId > 0 ? `&category_id=${categoryId}` : ''}`
    return new Promise((res, rej) => {
      httpClient.authRequest(
        `${BASE_URL}/shop/products?${query}`,
        {
          method: http.RequestMethod.GET,
          header: { 'Content-type': 'application/json' }
        }
      ).then((response: http.HttpResponse) => {
        const root: object = JSON.parse(response.result as string)
        const code: number = HomeRepository.readNumber(root, 'code')
        const errormsg: string = HomeRepository.readString(root, 'message')

        if (code === 0) {
          const data = (root as Record<string, object>)['data'] as object
          res(HomeRepository.parseGoodsPage(data))
        } else {
          rej(new Error(errormsg))
        }
      }).catch((err: Error) => {
        console.error(`[Home] getProductsByCategory failed: ${err.message}`)
        rej(new Error('网络异常，请稍后重试'))
      })
    })
  }

  // GET /shop/products/:id —— 商品详情（每次成功调用浏览量 +1，详情页兜底用）
  // 商品不存在或已下架返回 4001
  static getProductDetail(id: number): Promise<GoodsModel> {
    return new Promise((res, rej) => {
      httpClient.authRequest(
        `${BASE_URL}/shop/products/${id}`,
        {
          method: http.RequestMethod.GET,
          header: { 'Content-type': 'application/json' }
        }
      ).then((response: http.HttpResponse) => {
        const root: object = JSON.parse(response.result as string)
        const code: number = HomeRepository.readNumber(root, 'code')
        const errormsg: string = HomeRepository.readString(root, 'message')

        if (code === 0) {
          const data = (root as Record<string, object>)['data'] as object
          res(HomeRepository.parseGoods(data))
        } else {
          rej(new Error(errormsg))
        }
      }).catch((err: Error) => {
        console.error(`[Home] getProductDetail failed: ${err.message}`)
        rej(new Error('网络异常，请稍后重试'))
      })
    })
  }

  // ---------- 解析器：服务端 snake_case → 模型 camelCase ----------

  // 轮播图对象 → SwiperModel
  private static parseSwiper(data: object): SwiperModel {
    const banner = new SwiperModel()
    banner.id = HomeRepository.readNumber(data, 'id')
    banner.title = HomeRepository.readString(data, 'title')
    banner.imageUrl = HomeRepository.readString(data, 'image')
    banner.landingPageId = HomeRepository.readNumber(data, 'landing_page_id')
    banner.landingPageTitle = HomeRepository.readString(data, 'landing_page_title')
    banner.status = HomeRepository.readNumber(data, 'status')
    banner.createdAt = HomeRepository.readString(data, 'created_at')
    return banner
  }

  // 商品对象 → GoodsModel（含 tags/specs 子对象解析）
  private static parseGoods(data: object): GoodsModel {
    const goods = new GoodsModel()
    goods.id = HomeRepository.readNumber(data, 'id')
    goods.categoryId = HomeRepository.readNumber(data, 'category_id')
    goods.categoryName = HomeRepository.readString(data, 'category_name')
    goods.name = HomeRepository.readString(data, 'name')
    goods.description = HomeRepository.readString(data, 'description')
    goods.cover = HomeRepository.readString(data, 'cover')
    goods.images = HomeRepository.readStringArray(data, 'images')
    goods.tags = HomeRepository.readGoodsTags(data, 'tags')
    goods.specs = HomeRepository.readGoodsSpecs(data, 'specs')
    goods.price = HomeRepository.readNumber(data, 'price')
    goods.stock = HomeRepository.readNumber(data, 'stock')
    goods.sales = HomeRepository.readNumber(data, 'sales')
    goods.viewCount = HomeRepository.readNumber(data, 'view_count')
    goods.status = HomeRepository.readNumber(data, 'status')
    goods.createdAt = HomeRepository.readString(data, 'created_at')
    return goods
  }

  // 统一分页结构 → GoodsPage（items 逐项为商品对象）
  private static parseGoodsPage(data: object): GoodsPage {
    const page = new GoodsPage()
    page.total = HomeRepository.readNumber(data, 'total')
    page.page = HomeRepository.readNumber(data, 'page')
    page.size = HomeRepository.readNumber(data, 'size')
    page.hasMore = HomeRepository.readBoolean(data, 'has_more')
    const rawItems = (data as Record<string, object>)['items']
    if (Array.isArray(rawItems)) {
      const items = rawItems as Array<object>
      for (const item of items) {
        page.items.push(HomeRepository.parseGoods(item as object))
      }
    }
    return page
  }

  // 标签数组 [{name,color}, ...] → GoodsTag[]，非法项跳过
  private static readGoodsTags(data: object, key: string): GoodsTag[] {
    const value = (data as Record<string, object>)[key]
    const result: GoodsTag[] = []
    if (Array.isArray(value)) {
      const arr = value as Array<object>
      for (const item of arr) {
        result.push(HomeRepository.readGoodsTag(item as object))
      }
    }
    return result
  }

  // 单个标签对象 → GoodsTag
  private static readGoodsTag(data: object): GoodsTag {
    const tag = new GoodsTag()
    tag.name = HomeRepository.readString(data, 'name')
    tag.color = HomeRepository.readString(data, 'color')
    return tag
  }

  // 规格组数组 [{name, values[]}, ...] → GoodsSpec[]，非法项跳过
  private static readGoodsSpecs(data: object, key: string): GoodsSpec[] {
    const value = (data as Record<string, object>)[key]
    const result: GoodsSpec[] = []
    if (Array.isArray(value)) {
      const arr = value as Array<object>
      for (const item of arr) {
        result.push(HomeRepository.readGoodsSpec(item as object))
      }
    }
    return result
  }

  // 单个规格组对象 → GoodsSpec
  private static readGoodsSpec(data: object): GoodsSpec {
    const spec = new GoodsSpec()
    spec.name = HomeRepository.readString(data, 'name')
    spec.values = HomeRepository.readStringArray(data, 'values')
    return spec
  }

  // 分类对象 + 数组下标 → CategoryModel（id/name 来自服务端，symbol 按下标取符号池）
  private static parseCategory(data: object, index: number): CategoryModel {
    const category = new CategoryModel(
      HomeRepository.readNumber(data, 'id'),
      HomeRepository.readString(data, 'name'),
      HomeRepository.CATEGORY_ICONS[index % HomeRepository.CATEGORY_ICONS.length]
    )
    return category
  }

  //  从一个未知的 JSON 对象中安全地提取一个数字字段。如果该字段不存在、为空（null）、或者类型不是数字，它会安全地返回默认值 0，从而防止程序崩溃
  private static readNumber(obj: object, key: string): number {
    const value = (obj as Record<string, object>)[key]
    return typeof value === 'number' ? value : 0
  }

  private static readString(obj: object, key: string): string {
    const value = (obj as Record<string, object>)[key]
    return typeof value === 'string' ? value : ''
  }

  private static readBoolean(obj: object, key: string): boolean {
    const value = (obj as Record<string, object>)[key]
    return typeof value === 'boolean' ? value : false
  }

  // 安全读取字符串数组
  private static readStringArray(obj: object, key: string): string[] {
    const value = (obj as Record<string, object>)[key]
    if (Array.isArray(value)) {
      const arr = value as Array<object>
      const result: string[] = []
      for (const item of arr) {
        if (typeof item === 'string') {
          result.push(item)
        }
      }
      return result
    }
    return []
  }
}
