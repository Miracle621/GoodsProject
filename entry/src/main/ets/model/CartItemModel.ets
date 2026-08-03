import { GoodsModel } from './GoodsModel'

/**
 * 购物车条目模型
 *
 * 描述购物车中的一个商品条目：商品本体 + 购买数量。
 * 同一个商品在购物车中只保留一条记录，重复加购时仅累加数量。
 *
 * 可观察性说明：CartViewModel 中的 @Trace items 数组只观察数组级操作
 * （push/splice/整体赋值），修改数组内元素属性不会触发 UI 刷新。
 * 因此本类必须标记 @ObservedV2，且 count 标记 @Trace，
 * 数量增减（increase/decrease/重复加购）才能实时驱动界面刷新。
 */
@ObservedV2
export class CartItemModel {
  goods: GoodsModel  // 商品本体（购物车数据由商品数据源驱动，不可变引用，无需观察）
  @Trace count: number      // 购买数量（@Trace：数量变化可被 UI 实时观察）

  /**
   * 构造方法
   *
   * @param goods 商品本体
   * @param count 初始购买数量，默认 1
   */
  constructor(goods: GoodsModel, count: number = 1) {
    this.goods = goods
    this.count = count
  }
}
