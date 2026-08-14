import { OrderModel, OrderPage } from '../model/OrderModel'
import { OrderRepository } from '../repository/OrderRepository'
import { getAccessToken } from '../common/ApiConfig'

/**
 * 订单视图模型
 *
 * 集中管理订单列表（分页 + 状态筛选）、订单详情与支付/确认收货操作，
 * 供订单列表页、订单详情页与结算页（下单后跳详情）共享使用（Index 全局唯一实例）。
 *
 * 状态通过 @ObservedV2 + @Trace 管理：
 * - 列表：items + 分页三件套（page/hasMore/loading/loadingMore），仿 FeedViewModel
 * - 详情：currentOrder 为详情页数据源（与 GoodsDetailPage 的 currentGoods 同一约定）
 * - 操作：pay/receipt 成功后以服务端返回覆盖本地对应订单，保持列表与详情一致
 */
@ObservedV2
export class OrderViewModel {
  private static readonly PAGE_SIZE: number = 10 // 后端默认分页大小

  // —— 订单列表状态 ——
  @Trace orders: OrderModel[] = [] // 当前筛选条件下的订单列表
  @Trace status: number = 0        // 状态筛选：0 全部 / 1 待付款 / 2 待发货 / 3 待收货 / 4 已完成
  @Trace page: number = 0          // 已加载页码，0 表示未加载
  @Trace hasMore: boolean = true   // 是否还有下一页
  @Trace loading: boolean = false  // 首屏/下拉刷新中（防重入 + 显示 loading）
  @Trace loadingMore: boolean = false // 上滑加载更多中

  // —— 订单详情状态 ——
  @Trace currentOrder: OrderModel | undefined = undefined // 详情页数据源
  @Trace detailLoading: boolean = false                   // 详情加载中
  @Trace errorMsg: string = ''                            // 最近一次错误信息（View 用它 toast）

  constructor() {
    // 开屏已登录时自动拉取订单（与 HomeViewModel 开屏加载同一约定）
    if (getAccessToken() !== '') {
      this.loadFirstPage()
    }
  }

  /**
   * 切换状态筛选：重置列表后加载第 1 页
   *
   * @param status 订单状态（0 全部 / 1 待付款 / 2 待发货 / 3 待收货 / 4 已完成）
   */
  switchStatus(status: number): void {
    if (this.status === status && this.orders.length > 0) {
      return
    }
    this.status = status
    this.loadFirstPage()
  }

  /**
   * 首屏 / 下拉刷新：重置到第 1 页（按当前 status 筛选）
   */
  loadFirstPage(): void {
    if (this.loading) {
      return
    }
    this.loading = true
    this.errorMsg = ''
    OrderRepository.getOrderList(this.status, 1, OrderViewModel.PAGE_SIZE).then((page: OrderPage) => {
      this.orders = page.items
      this.page = page.page
      this.hasMore = page.hasMore
    }).catch((err: Error) => {
      this.errorMsg = err.message
    }).finally(() => {
      this.loading = false
    })
  }

  /**
   * 上滑加载更多：防重入 + hasMore 兜底（骨架仿 FeedViewModel.loadMore）
   */
  loadMore(): void {
    if (!this.hasMore || this.loading || this.loadingMore) {
      return
    }
    this.loadingMore = true
    OrderRepository.getOrderList(this.status, this.page + 1, OrderViewModel.PAGE_SIZE)
      .then((page: OrderPage) => {
        this.orders = this.orders.concat(page.items) // 追加，勿覆盖
        this.page = page.page
        this.hasMore = page.hasMore
      }).catch((err: Error) => {
        this.errorMsg = err.message
      }).finally(() => {
        this.loadingMore = false
      })
  }

  /**
   * 下单（结算页入口）：勾选购物车条目 + 收货地址 → 生成待付款订单
   *
   * 成功后写入 currentOrder（供详情页直接渲染），并重拉订单列表第 1 页，
   * 保证「我的订单」下次进入即为最新数据。
   *
   * @param cartItemIds 勾选的购物车条目 ID（1-50 个，必须全部属于当前用户）
   * @param addressId   收货地址 ID
   */
  createOrder(cartItemIds: number[], addressId: number): Promise<OrderModel> {
    return OrderRepository.createOrder(cartItemIds, addressId).then((order: OrderModel) => {
      this.currentOrder = order
      // 下单成功后服务端已删除对应购物车项，列表回到第 1 页同步
      this.loadFirstPage()
      return order
    }).catch((err: Error) => {
      this.errorMsg = err.message
      throw err
    })
  }

  /**
   * 加载订单详情（详情页数据源）：成功后写入 currentOrder
   *
   * @param id 订单 ID
   */
  loadDetail(id: number): Promise<OrderModel> {
    this.detailLoading = true
    return OrderRepository.getOrderDetail(id).then((order: OrderModel) => {
      this.currentOrder = order
      return order
    }).catch((err: Error) => {
      this.errorMsg = err.message
      throw err
    }).finally(() => {
      this.detailLoading = false
    })
  }

  /**
   * 支付订单（模拟）：仅待付款可支付，成功后更新本地订单（列表项 + 详情源）
   *
   * @param id 订单 ID
   */
  payOrder(id: number): Promise<OrderModel> {
    return OrderRepository.payOrder(id).then((order: OrderModel) => {
      this.applyOrder(order)
      return order
    }).catch((err: Error) => {
      this.errorMsg = err.message
      throw err
    })
  }

  /**
   * 确认收货：待发货/待收货 → 已完成，成功后更新本地订单
   *
   * @param id 订单 ID
   */
  confirmReceipt(id: number): Promise<OrderModel> {
    return OrderRepository.confirmReceipt(id).then((order: OrderModel) => {
      this.applyOrder(order)
      return order
    }).catch((err: Error) => {
      this.errorMsg = err.message
      throw err
    })
  }

  /**
   * 支付 / 确认收货成功后同步本地数据：
   * 列表项整体替换（服务端状态机已推进），详情源若指向同一订单也同步覆盖
   */
  private applyOrder(order: OrderModel): void {
    this.orders = this.orders.map((o: OrderModel) => o.id === order.id ? order : o)
    if (this.currentOrder && this.currentOrder.id === order.id) {
      this.currentOrder = order
    }
  }

  /**
   * 清空内存数据（登出 / 会话过期时调用，服务端数据不动，下次登录重新拉取）
   */
  clear(): void {
    this.orders = []
    this.currentOrder = undefined
    this.page = 0
    this.hasMore = true
    this.errorMsg = ''
  }
}
