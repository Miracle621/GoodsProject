import { CartItemModel } from '../model/CartItemModel'
import { CartRepository } from '../repository/CartRepository'
import { getAccessToken } from '../common/ApiConfig'

/**
 * 购物车视图模型
 *
 * 集中管理购物车数据与业务逻辑，供商品详情页（半屏购物车 CartSheet）、
 * 购物车 Tab（CartPage）与 Tab 角标共享使用（Index 全局唯一实例）。
 *
 * 数据以服务端为准：加购/改数量/删除均直接调用接口，列表加载自 GET /shop/cart，
 * 同一账号在任意设备/重启后数据保持一致。
 *
 * 状态通过 @ObservedV2 + @Trace 管理，购物车视图可实时响应增删改与选中变化。
 */
@ObservedV2
export class CartViewModel {
  @Trace items: CartItemModel[] = [] // 购物车条目列表
  @Trace loading: boolean = false    // 列表加载中（首屏/下拉刷新，防重入）
  @Trace errorMsg: string = ''       // 最近一次错误信息（View 用它 toast）

  constructor() {
    // 开屏已登录时自动拉取购物车（与 HomeViewModel 开屏加载同一约定）
    if (getAccessToken() !== '') {
      this.loadCart()
    }
  }

  /**
   * 拉取购物车列表（首屏 / 下拉刷新 / 登录成功后调用）
   * 成功后整体替换 items，同时清空错误信息。
   */
  loadCart(): void {
    if (this.loading) {
      return
    }
    this.loading = true
    this.errorMsg = ''
    CartRepository.getCartList().then((list: CartItemModel[]) => {
      this.items = list
    }).catch((err: Error) => {
      this.errorMsg = err.message
    }).finally(() => {
      this.loading = false
    })
  }

  /**
   * 加入购物车
   *
   * 直接调服务端接口，服务端会按「同商品同规格」自动合并数量（上限 99）。
   * 成功后重拉列表，保证本地数据与服务端一致（合并、上限截断后的最新值）。
   *
   * @param productId 商品 ID
   * @param specText  规格选择文本（如 "颜色:黑色"，未选规格传空串）
   * @param quantity  加入数量，默认 1
   */
  addGoods(productId: number, specText: string, quantity: number = 1): Promise<CartItemModel> {
    return CartRepository.addToCart(productId, specText, quantity).then((item: CartItemModel) => {
      // 合并/上限逻辑在服务端，直接重拉列表以同步真实状态
      this.loadCart()
      return item
    }).catch((err: Error) => {
      this.errorMsg = err.message
      throw err
    })
  }

  /**
   * 数量 +1
   * 上限取 min(stock, 99)，已达上限或请求在途时忽略（防连点）。
   *
   * @param id 购物车条目 ID
   */
  increase(id: number): void {
    const item = this.items.find((i: CartItemModel) => i.id === id)
    if (!item || !item.available || item.pending) {
      return
    }
    const cap = this.maxQuantity(item)
    if (item.quantity >= cap) {
      return
    }
    this.updateQuantity(item, item.quantity + 1)
  }

  /**
   * 数量 -1
   * 下限 1（服务端 quantity 最小 1，减到 1 后不可再减，删除请用 remove）。
   *
   * @param id 购物车条目 ID
   */
  decrease(id: number): void {
    const item = this.items.find((i: CartItemModel) => i.id === id)
    if (!item || !item.available || item.pending) {
      return
    }
    if (item.quantity <= 1) {
      return
    }
    this.updateQuantity(item, item.quantity - 1)
  }

  /**
   * 修改数量（内部方法）：请求在途标记 + 调接口，成功后以服务端返回为准更新本地条目
   *
   * @param item     目标条目
   * @param quantity 新数量
   */
  private updateQuantity(item: CartItemModel, quantity: number): void {
    item.pending = true
    CartRepository.updateQuantity(item.id, quantity).then((fresh: CartItemModel) => {
      // 用服务端返回的最新条目覆盖本地（价格/库存/数量可能已变化）
      item.quantity = fresh.quantity
      item.pending = false
    }).catch((err: Error) => {
      item.pending = false
      this.errorMsg = err.message
    })
  }

  /**
   * 从购物车移除指定条目（调服务端删除成功后移除本地）
   *
   * @param id 购物车条目 ID
   */
  remove(id: number): void {
    CartRepository.removeItem(id).then(() => {
      this.items = this.items.filter((i: CartItemModel) => i.id !== id)
    }).catch((err: Error) => {
      this.errorMsg = err.message
    })
  }

  /**
   * 一键移除所有失效条目（商品已下架/删除，available=false）
   */
  removeUnavailable(): void {
    const ids: number[] = this.items.filter((i: CartItemModel) => !i.available).map((i: CartItemModel) => i.id)
    if (ids.length === 0) {
      return
    }
    // 逐个删除：任一失败不影响其他；全部完成后统一重拉一次，简化状态同步
    let done: number = 0
    for (const id of ids) {
      CartRepository.removeItem(id).finally(() => {
        done += 1
        if (done >= ids.length) {
          this.loadCart()
        }
      })
    }
  }

  /**
   * 立即购买（详情页「立即购买」入口）
   *
   * API 7.11 下单只支持 cart_item_ids，因此「立即购买」复用购物车通道：
   * 1. 调服务端加购（同商品同规格自动合并）
   * 2. 重拉列表后取消其他条目勾选、仅勾选刚加购的条目（selected 是 @Trace，重拉后需重设）
   * 3. 结算页（CheckoutPage）从 selectedItems 读取，即仅结算本次购买的商品
   *
   * @param productId 商品 ID
   * @param specText  规格选择文本
   * @param quantity  购买数量
   * @returns 加购后的条目（供调用方定位并勾选）
   */
  buyNow(productId: number, specText: string, quantity: number): Promise<CartItemModel> {
    return CartRepository.addToCart(productId, specText, quantity).then((item: CartItemModel) => {
      // 重拉列表拿到最新条目（合并/上限后的真实状态），再单独勾选本次购买项
      return this.loadCartAndSelect(item.id)
    }).catch((err: Error) => {
      this.errorMsg = err.message
      throw err
    })
  }

  // 立即购买内部：重拉列表后取消其他勾选、仅勾选目标条目（返回目标条目）
  private loadCartAndSelect(targetId: number): Promise<CartItemModel> {
    return new Promise<CartItemModel>((res, rej) => {
      CartRepository.getCartList().then((list: CartItemModel[]) => {
        this.items = list
        // 取消全部勾选，仅勾选目标条目（重拉后 selected 均为 false）
        this.items.forEach((i: CartItemModel) => {
          i.selected = i.id === targetId
        })
        const target = this.items.find((i: CartItemModel) => i.id === targetId)
        if (target) {
          res(target)
        } else {
          rej(new Error('商品已失效，请重新选择'))
        }
      }).catch((err: Error) => {
        rej(err)
      })
    })
  }

  /**
   * 切换单个条目的勾选状态（不勾选失效商品）
   *
   * @param id 购物车条目 ID
   */
  toggleSelect(id: number): void {
    const item = this.items.find((i: CartItemModel) => i.id === id)
    if (!item || !item.available) {
      return
    }
    item.selected = !item.selected
  }

  /**
   * 全选 / 取消全选
   *
   * @param all true 全选（只勾选有效商品）/ false 全不选
   */
  selectAll(all: boolean): void {
    this.items.forEach((i: CartItemModel) => {
      if (i.available) {
        i.selected = all
      }
    })
  }

  /**
   * 已勾选的有效条目（结算页「商品清单」与下单参数 cart_item_ids 的数据源）
   */
  get selectedItems(): CartItemModel[] {
    return this.items.filter((i: CartItemModel) => i.selected && i.available)
  }

  /**
   * 当前是否已全选（有效商品全部勾选时返回 true，用于底部「全选」Checkbox 回显）
   */
  get allSelected(): boolean {
    const valid = this.items.filter((i: CartItemModel) => i.available)
    return valid.length > 0 && valid.every((i: CartItemModel) => i.selected)
  }

  /**
   * 已勾选条目数量（底部结算栏「共 n 件」按勾选件数展示）
   */
  get selectedCount(): number {
    let count: number = 0
    this.items.forEach((i: CartItemModel) => {
      if (i.selected) {
        count += i.quantity
      }
    })
    return count
  }

  /**
   * 合计金额（元）：仅统计已勾选的有效条目，供购物车页底部结算栏展示
   */
  get totalPrice(): number {
    let total: number = 0
    this.items.forEach((i: CartItemModel) => {
      if (i.selected && i.available) {
        total += i.price * i.quantity
      }
    })
    return total
  }

  /**
   * 全部有效条目合计金额（元）：半屏购物车 CartSheet 无勾选交互，
   * 展示全部有效商品的总价（勾选态不参与，见 totalPrice）
   */
  get allPrice(): number {
    let total: number = 0
    this.items.forEach((i: CartItemModel) => {
      if (i.available) {
        total += i.price * i.quantity
      }
    })
    return total
  }

  /**
   * 购物车商品总件数（全部条目件数之和，Tab 角标用）
   */
  get totalCount(): number {
    let count: number = 0
    this.items.forEach((i: CartItemModel) => {
      count += i.quantity
    })
    return count
  }

  /**
   * 条目数量上限：取库存与 99 的较小值（服务端上限 99；库存不足按库存截断）
   */
  private maxQuantity(item: CartItemModel): number {
    if (item.stock > 0 && item.stock < 99) {
      return item.stock
    }
    return 99
  }

  /**
   * 清空购物车（半屏「清空」用）：遍历删除全部条目，服务端逐个删除后重拉列表
   * 逐个删除保证任一失败不影响其他；全部完成后统一 loadCart 同步最新状态
   */
  clearCart(): void {
    const ids: number[] = this.items.map((i: CartItemModel) => i.id)
    if (ids.length === 0) {
      return
    }
    let done: number = 0
    for (const id of ids) {
      CartRepository.removeItem(id).finally(() => {
        done += 1
        if (done >= ids.length) {
          this.loadCart()
        }
      })
    }
  }

  /**
   * 清空内存列表（登出 / 会话过期时调用，服务端数据不动，下次登录重新拉取）
   */
  clear(): void {
    this.items = []
    this.errorMsg = ''
  }
}
