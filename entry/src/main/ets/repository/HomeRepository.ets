import { GoodsModel } from '../model/GoodsModel'
import { CategoryModel } from '../model/CategoryModel'
import { SwiperModel } from '../model/SwiperModel'

/**
 * 首页数据仓库
 *
 * 数据访问层：统一提供首页所需的商品、分类、轮播图数据源。
 * 当前为演示环境本地模拟数据，后续可替换为网络请求（对接 shop 接口）而不影响 ViewModel。
 */
export class HomeRepository {
  fetchGoods(): GoodsModel[] {
    return [
      new GoodsModel(1, '智能手机', 299, '1', '好用'),
      new GoodsModel(2, '智能手表', 299, '1', '好用'),
      new GoodsModel(3, '蓝牙耳机', 299, '1', '好用'),
      new GoodsModel(4, '蓝牙音箱', 299, '1', '好用'),
      new GoodsModel(5, '运动手环', 299, '1', '好用'),
    ]
  }

  fetchCategories(): CategoryModel[] {
    return [
      new CategoryModel('新品首发', $r('sys.symbol.star_fill')),
      new CategoryModel('数码科技', $r('sys.symbol.display')),
      new CategoryModel('服饰箱包', $r('sys.symbol.bag_fill')),
      new CategoryModel('美妆护肤', $r('sys.symbol.leaf_fill')),
      new CategoryModel('运动户外', $r('sys.symbol.shoe')),
      new CategoryModel('家居生活', $r('sys.symbol.sofa_fill')),
      new CategoryModel('美食生鲜', $r('sys.symbol.fork_knife_fill')),
      new CategoryModel('更多优惠', $r('sys.symbol.ticket_fill')),
    ]
  }

  fetchBanners(): SwiperModel[] {
    return [
      new SwiperModel('1', $rawfile('147316745_p0_master1200.jpg'), '好物优选'),
      new SwiperModel('2', $rawfile('147309614_p0_master1200.jpg'), '品质保障'),
      new SwiperModel('3', $rawfile('147255542_p0_master1200.jpg'), '价格实惠'),
    ]
  }
}
