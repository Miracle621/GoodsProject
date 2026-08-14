/**
 * 订单模型
 *
 * 与服务端订单接口（7.11-7.15）返回的 OrderVO 对齐：
 * - OrderItemModel：订单明细（下单时商品快照，商品后续修改/删除不影响历史订单）
 * - OrderModel：订单对象（含明细 items / 收货快照 / 快递单号 / 状态）
 * - OrderPage：我的订单列表统一分页结构
 *
 * 订单状态机：1 待付款 → 2 待发货（支付后）→ 3 待收货（商家发货后）→ 4 已完成（确认收货）
 * statusText 为服务端返回的中文状态（如「待付款」），客户端直接展示。
 */

@ObservedV2
export class OrderItemModel {
  productId: number = 0 // 商品 ID（下单时快照）
  userId: number = 0    // 商家用户 ID（下单时快照）
  name: string = ''     // 商品名称（下单时快照）
  cover: string = ''    // 商品封面相对路径（下单时快照，视图层 resolveUrl() 拼接）
  specText: string = '' // 规格选择文本
  price: number = 0     // 下单时单价（元，快照）
  quantity: number = 1  // 购买数量
}

@ObservedV2
export class OrderModel {
  id: number = 0                 // 订单 ID（支付/确认收货/详情路径参数）
  orderNo: string = ''           // 订单号（展示用）
  totalAmount: number = 0        // 订单总额（元）
  status: number = 1             // 订单状态：1 待付款 / 2 待发货 / 3 待收货 / 4 已完成
  statusText: string = ''        // 状态中文文案（服务端返回）
  receiverName: string = ''      // 收货人（地址快照）
  receiverPhone: string = ''     // 收货电话（地址快照）
  receiverAddr: string = ''      // 收货地址（省市区+详细，地址快照）
  trackingCompany: string = ''   // 快递公司（商家发货后写入，可空）
  trackingNo: string = ''        // 快递单号（商家发货后写入，可空）
  items: OrderItemModel[] = []   // 订单明细（商品快照）
  @Trace pending: boolean = false // 操作请求在途（支付/确认收货防连点）
  createdAt: string = ''         // 下单时间（RFC3339）

  /** 是否待付款（可支付） */
  get isPendingPay(): boolean {
    return this.status === 1
  }

  /** 是否可确认收货：待发货 / 待收货（7.15 两种状态均可触发，幂等跳到已完成） */
  get canReceipt(): boolean {
    return this.status === 2 || this.status === 3
  }

  /** 收货信息拼接（详情页展示） */
  get receiverText(): string {
    return `${this.receiverName}  ${this.receiverPhone}`
  }
}

/** 订单分页结构（统一分页：items / total / page / size / has_more） */
export class OrderPage {
  items: OrderModel[] = []
  total: number = 0
  page: number = 1
  size: number = 10
  hasMore: boolean = false
}
