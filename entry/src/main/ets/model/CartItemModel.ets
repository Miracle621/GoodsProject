/**
 * 购物车条目模型
 *
 * 与服务端购物车接口（7.8 GET /shop/cart）返回的 CartItemVO 对齐：
 * 条目携带商品快照（名称/封面/单价/库存），不依赖商品列表数据源，
 * 即使商品后续被修改/删除，购物车仍能独立展示。
 *
 * 可观察性说明：CartViewModel 中的 @Trace items 数组只观察数组级操作
 * （push/splice/整体赋值），修改数组内元素属性不会触发 UI 刷新。
 * 因此本类必须标记 @ObservedV2，且以下字段标记 @Trace：
 * - quantity：数量增减（increase/decrease）实时驱动界面刷新
 * - selected：勾选状态（单选/全选）实时驱动底部合计栏刷新
 * - pending：数量修改请求在途标记（防连点）
 */
@ObservedV2
export class CartItemModel {
  id: number = 0        // 购物车条目 ID（服务端生成，PUT/DELETE 路径参数用）
  productId: number = 0 // 商品 ID（跳转商品详情页用）
  name: string = ''     // 商品名称（服务端快照）
  cover: string = ''    // 商品封面图相对路径（视图层 resolveUrl() 拼接）
  price: number = 0     // 商品单价（元，服务端快照）
  stock: number = 0     // 商品库存（服务端快照，客户端据此限制数量上限）
  specText: string = '' // 规格选择文本（如 "颜色:黑色;容量:256G"）
  available: boolean = true // 商品是否存在且上架；false 时前端置灰并提示移除
  createdAt: string = ''    // 加入时间（RFC3339）
  @Trace quantity: number = 1 // 购买数量（1-99，服务端上限 99）
  @Trace selected: boolean = false // 是否勾选（参与结算）
  @Trace pending: boolean = false  // 数量修改请求在途，防止连续点击重复提交

  /**
   * 构造方法
   *
   * @param id          购物车条目 ID
   * @param productId   商品 ID
   * @param name        商品名称
   * @param cover       商品封面图相对路径
   * @param price       商品单价（元）
   * @param stock       商品库存
   * @param specText    规格选择文本
   * @param quantity    购买数量，默认 1
   * @param available   商品是否有效（存在且上架），默认 true
   * @param createdAt   加入时间
   */
  constructor(id: number = 0, productId: number = 0, name: string = '', cover: string = '',
    price: number = 0, stock: number = 0, specText: string = '', quantity: number = 1,
    available: boolean = true, createdAt: string = '') {
    this.id = id
    this.productId = productId
    this.name = name
    this.cover = cover
    this.price = price
    this.stock = stock
    this.specText = specText
    this.quantity = quantity
    this.available = available
    this.createdAt = createdAt
  }
}
