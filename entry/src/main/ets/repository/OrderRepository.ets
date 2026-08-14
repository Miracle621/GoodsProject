import { OrderItemModel, OrderModel, OrderPage } from '../model/OrderModel'
import { httpClient } from '../common/HttpClient'
import { BASE_URL } from '../common/ApiConfig'
import { http } from '@kit.NetworkKit'

/**
 * 订单数据仓库
 *
 * 数据访问层：统一提供订单接口的数据源（见 docs/api.md 第 7 章 7.11-7.15）：
 * - POST   /shop/orders              下单（cart_item_ids + address_id，默认待付款）
 * - POST   /shop/orders/:id/pay      支付（模拟，仅待付款可支付）
 * - GET    /shop/orders?status=      我的订单列表（状态筛选 + 统一分页）
 * - GET    /shop/orders/:id          订单详情（含明细）
 * - POST   /shop/orders/:id/receipt  确认收货（待发货/待收货 → 已完成）
 *
 * 全部走 httpClient.authRequest（自动携带 token、401 自动刷新重放、滑动续期）。
 * 各方法返回 Promise，snake_case 响应在解析器中映射为模型的 camelCase 字段。
 */
export class OrderRepository {
  // POST /shop/orders —— 下单
  // cartItemIds 勾选的购物车条目 ID（1-50 个，必须全部属于当前用户）；
  // addressId 收货地址 ID（不存在返回 4501）。
  // 事务：校验库存 → 扣减库存/累加销量 → 商品与地址快照写入明细 → 删除已下单购物车项。
  static createOrder(cartItemIds: number[], addressId: number): Promise<OrderModel> {
    return new Promise((res, rej) => {
      httpClient.authRequest(
        `${BASE_URL}/shop/orders`,
        {
          method: http.RequestMethod.POST,
          header: { 'Content-type': 'application/json' },
          extraData: JSON.stringify({ cart_item_ids: cartItemIds, address_id: addressId })
        }
      ).then((response: http.HttpResponse) => {
        const root: object = JSON.parse(response.result as string)
        const code: number = OrderRepository.readNumber(root, 'code')
        const errorMsg: string = OrderRepository.readString(root, 'message')
        if (code === 0) {
          const data = (root as Record<string, object>)['data'] as object
          res(OrderRepository.parseOrder(data))
        } else {
          rej(new Error(errorMsg))
        }
      }).catch((err: Error) => {
        console.error(`[Order] createOrder failed: ${err.message}`)
        rej(new Error('下单失败，请稍后重试'))
      })
    })
  }

  // POST /shop/orders/:id/pay —— 支付（模拟）
  // 仅「待付款」订单可支付，成功后进入「待发货」（status=2）；其他状态返回 4404。
  static payOrder(id: number): Promise<OrderModel> {
    return OrderRepository.postAction(`${BASE_URL}/shop/orders/${id}/pay`, '[Order] payOrder failed: ')
  }

  // POST /shop/orders/:id/receipt —— 确认收货
  // 待发货/待收货 → 已完成；状态不允许时返回 4404。
  static confirmReceipt(id: number): Promise<OrderModel> {
    return OrderRepository.postAction(`${BASE_URL}/shop/orders/${id}/receipt`, '[Order] confirmReceipt failed: ')
  }

  // GET /shop/orders?status=&page=&size= —— 我的订单列表
  // status 可选：1 待付款 / 2 待发货 / 3 待收货 / 4 已完成，不传或非法值查全部。
  // 统一分页结构，每项为订单对象（含 items 明细）。
  static getOrderList(status: number, page: number, size: number): Promise<OrderPage> {
    const statusQuery: string = status > 0 ? `&status=${status}` : ''
    return new Promise((res, rej) => {
      httpClient.authRequest(
        `${BASE_URL}/shop/orders?page=${page}&size=${size}${statusQuery}`,
        { method: http.RequestMethod.GET }
      ).then((response: http.HttpResponse) => {
        const root: object = JSON.parse(response.result as string)
        const code: number = OrderRepository.readNumber(root, 'code')
        const errorMsg: string = OrderRepository.readString(root, 'message')
        if (code === 0) {
          const data = (root as Record<string, object>)['data'] as object
          res(OrderRepository.parseOrderPage(data))
        } else {
          rej(new Error(errorMsg))
        }
      }).catch((err: Error) => {
        console.error(`[Order] getOrderList failed: ${err.message}`)
        rej(new Error('加载订单失败，请稍后重试'))
      })
    })
  }

  // GET /shop/orders/:id —— 订单详情
  // 返回单个订单对象（含明细）；他人订单返回 4403，不存在返回 4402。
  static getOrderDetail(id: number): Promise<OrderModel> {
    return new Promise((res, rej) => {
      httpClient.authRequest(
        `${BASE_URL}/shop/orders/${id}`,
        { method: http.RequestMethod.GET }
      ).then((response: http.HttpResponse) => {
        const root: object = JSON.parse(response.result as string)
        const code: number = OrderRepository.readNumber(root, 'code')
        const errorMsg: string = OrderRepository.readString(root, 'message')
        if (code === 0) {
          const data = (root as Record<string, object>)['data'] as object
          res(OrderRepository.parseOrder(data))
        } else {
          rej(new Error(errorMsg))
        }
      }).catch((err: Error) => {
        console.error(`[Order] getOrderDetail failed: ${err.message}`)
        rej(new Error('网络异常，请稍后重试'))
      })
    })
  }

  // ---------- 通用请求 ----------

  // POST 无请求体的订单动作（支付 / 确认收货），返回更新后的订单对象
  private static postAction(url: string, logTag: string): Promise<OrderModel> {
    return new Promise((res, rej) => {
      httpClient.authRequest(
        url,
        { method: http.RequestMethod.POST }
      ).then((response: http.HttpResponse) => {
        const root: object = JSON.parse(response.result as string)
        const code: number = OrderRepository.readNumber(root, 'code')
        const errorMsg: string = OrderRepository.readString(root, 'message')
        if (code === 0) {
          const data = (root as Record<string, object>)['data'] as object
          res(OrderRepository.parseOrder(data))
        } else {
          rej(new Error(errorMsg))
        }
      }).catch((err: Error) => {
        console.error(`${logTag}${err.message}`)
        rej(new Error('操作失败，请稍后重试'))
      })
    })
  }

  // ---------- 解析器：服务端 snake_case → 模型 camelCase ----------

  // 订单明细对象 → OrderItemModel
  private static parseOrderItem(data: object): OrderItemModel {
    const item = new OrderItemModel()
    item.productId = OrderRepository.readNumber(data, 'product_id')
    item.userId = OrderRepository.readNumber(data, 'user_id')
    item.name = OrderRepository.readString(data, 'name')
    item.cover = OrderRepository.readString(data, 'cover')
    item.specText = OrderRepository.readString(data, 'spec_text')
    item.price = OrderRepository.readNumber(data, 'price')
    item.quantity = OrderRepository.readNumber(data, 'quantity') > 0 ? OrderRepository.readNumber(data, 'quantity') : 1
    return item
  }

  // 订单对象 → OrderModel（含明细 items）
  private static parseOrder(data: object): OrderModel {
    const order = new OrderModel()
    order.id = OrderRepository.readNumber(data, 'id')
    order.orderNo = OrderRepository.readString(data, 'order_no')
    order.totalAmount = OrderRepository.readNumber(data, 'total_amount')
    order.status = OrderRepository.readNumber(data, 'status')
    order.statusText = OrderRepository.readString(data, 'status_text')
    order.receiverName = OrderRepository.readString(data, 'receiver_name')
    order.receiverPhone = OrderRepository.readString(data, 'receiver_phone')
    order.receiverAddr = OrderRepository.readString(data, 'receiver_addr')
    order.trackingCompany = OrderRepository.readString(data, 'tracking_company')
    order.trackingNo = OrderRepository.readString(data, 'tracking_no')
    order.createdAt = OrderRepository.readString(data, 'created_at')

    const rawItems = (data as Record<string, object>)['items']
    if (Array.isArray(rawItems)) {
      const arr = rawItems as Array<object>
      for (const item of arr) {
        order.items.push(OrderRepository.parseOrderItem(item as object))
      }
    }
    return order
  }

  // 分页结构解析：items / total / page / size / has_more
  private static parseOrderPage(data: object): OrderPage {
    const page = new OrderPage()
    page.total = OrderRepository.readNumber(data, 'total')
    page.page = OrderRepository.readNumber(data, 'page')
    page.size = OrderRepository.readNumber(data, 'size')
    page.hasMore = OrderRepository.readBoolean(data, 'has_more')
    const rawItems = (data as Record<string, object>)['items']
    if (Array.isArray(rawItems)) {
      const arr = rawItems as Array<object>
      for (const item of arr) {
        page.items.push(OrderRepository.parseOrder(item as object))
      }
    }
    return page
  }

  // 从一个未知的 JSON 对象中安全地提取一个数字字段，缺失/为空/非数字时返回默认值 0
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
}
