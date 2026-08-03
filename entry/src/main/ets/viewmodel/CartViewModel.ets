import { GoodsModel } from '../model/GoodsModel'
import { CartItemModel } from '../model/CartItemModel'

/**
 * 购物车视图模型
 *
 * 集中管理购物车数据与业务逻辑，供商品详情页（半屏购物车）与后续购物车 Tab 复用。
 * 状态通过 @ObservedV2 + @Trace 管理，购物车视图可实时响应增删改。
 */
@ObservedV2
export class CartViewModel {
  // 购物车条目列表（同一商品仅一条记录）
  @Trace items: CartItemModel[] = []

  /**
   * 加入购物车
   *
   * 商品已存在时仅将数量累加，否则新增条目。
   *
   * @param goods 待加入的商品
   * @param count 加入的数量，默认 1
   */
  addGoods(goods: GoodsModel, count: number = 1): void {
    const exist = this.items.find((item: CartItemModel) => item.goods.id === goods.id)
    if (exist) {
      exist.count += count
    } else {
      this.items.push(new CartItemModel(goods, count))
    }
  }

  /**
   * 数量 +1
   *
   * @param id 商品 id
   */
  increase(id: number): void {
    const item = this.items.find((i: CartItemModel) => i.goods.id === id)
    if (item) {
      item.count += 1
    }
  }

  /**
   * 数量 -1（减到 0 时自动从购物车移除）
   *
   * @param id 商品 id
   */
  decrease(id: number): void {
    const index = this.items.findIndex((i: CartItemModel) => i.goods.id === id)
    if (index === -1) {
      return
    }
    this.items[index].count -= 1
    if (this.items[index].count <= 0) {
      this.items.splice(index, 1)
    }
  }

  /**
   * 从购物车移除指定商品
   *
   * @param id 商品 id
   */
  remove(id: number): void {
    this.items = this.items.filter((i: CartItemModel) => i.goods.id !== id)
  }

  /**
   * 清空购物车
   */
  clear(): void {
    this.items = []
  }

  /**
   * 合计金额（元）
   */
  get totalPrice(): number {
    let total: number = 0
    this.items.forEach((i: CartItemModel) => {
      total += i.goods.price * i.count
    })
    return total
  }

  /**
   * 购物车商品总件数
   */
  get totalCount(): number {
    let count: number = 0
    this.items.forEach((i: CartItemModel) => {
      count += i.count
    })
    return count
  }
}
