import { GoodsModel } from '../model/GoodsModel'
import { CategoryModel } from '../model/CategoryModel'


@ObservedV2
export class ViewGoodsModel {
  @Trace goods: GoodsModel[] = []
  @Trace categories: CategoryModel[] = []

  constructor() {
    this.initData()
  }


  private initData() {
    this.goods = [
      new GoodsModel('1', '智能手机', 299, '1', '好用'),
      new GoodsModel('2', '智能手表', 299, '1', '好用'),
      new GoodsModel('3', '蓝牙耳机', 299, '1', '好用'),
      new GoodsModel('4', '蓝牙音箱', 299, '1', '好用'),
      new GoodsModel('5', '运动手环', 299, '1', '好用'),
    ]
    this.categories = [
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
}