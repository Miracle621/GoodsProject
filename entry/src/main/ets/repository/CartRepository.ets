import { CartItemModel } from '../model/CartItemModel'
import { httpClient } from '../common/HttpClient'
import { BASE_URL } from '../common/ApiConfig'
import { http } from '@kit.NetworkKit'

/**
 * 购物车数据仓库
 *
 * 数据访问层：统一提供购物车接口的数据源（见 docs/api.md 第 7 章 7.7-7.10）：
 * - POST   /shop/cart       加入购物车（同商品同规格自动合并数量，上限 99）
 * - GET    /shop/cart       购物车列表（无分页数组，含商品快照）
 * - PUT    /shop/cart/:id   修改条目数量（1-99）
 * - DELETE /shop/cart/:id   删除条目
 *
 * 全部走 httpClient.authRequest（自动携带 token、401 自动刷新重放、滑动续期）。
 * 各方法返回 Promise，snake_case 响应在解析器中映射为模型的 camelCase 字段。
 */
export class CartRepository {
  // POST /shop/cart —— 加入购物车
  // productId 商品 ID（必须存在且上架，否则 4001）；specText 规格文本（≤255，可空）；
  // quantity 数量 1-99（默认 1）。同商品同规格自动合并，响应为新条目对象。
  static addToCart(productId: number, specText: string, quantity: number): Promise<CartItemModel> {
    return new Promise((res, rej) => {
      httpClient.authRequest(
        `${BASE_URL}/shop/cart`,
        {
          method: http.RequestMethod.POST,
          header: { 'Content-type': 'application/json' },
          extraData: JSON.stringify({ product_id: productId, spec_text: specText, quantity: quantity })
        }
      ).then((response: http.HttpResponse) => {
        const root: object = JSON.parse(response.result as string)
        const code: number = CartRepository.readNumber(root, 'code')
        const errorMsg: string = CartRepository.readString(root, 'message')
        if (code === 0) {
          const data = (root as Record<string, object>)['data'] as object
          res(CartRepository.parseCartItem(data))
        } else {
          rej(new Error(errorMsg))
        }
      }).catch((err: Error) => {
        console.error(`[Cart] addToCart failed: ${err.message}`)
        rej(new Error('加入购物车失败，请稍后重试'))
      })
    })
  }

  // GET /shop/cart —— 购物车列表
  // 返回当前用户购物车全部条目（无分页数组），失效商品 available=false 供前端提示移除。
  static getCartList(): Promise<CartItemModel[]> {
    return new Promise((res, rej) => {
      httpClient.authRequest(
        `${BASE_URL}/shop/cart`,
        {
          method: http.RequestMethod.GET,
          header: { 'Content-type': 'application/json' }
        }
      ).then((response: http.HttpResponse) => {
        const root: object = JSON.parse(response.result as string)
        const code: number = CartRepository.readNumber(root, 'code')
        const errorMsg: string = CartRepository.readString(root, 'message')
        if (code === 0) {
          const data = (root as Record<string, object>)['data']
          const result: CartItemModel[] = []
          if (Array.isArray(data)) {
            const arr = data as Array<object>
            for (const item of arr) {
              result.push(CartRepository.parseCartItem(item as object))
            }
          }
          res(result)
        } else {
          rej(new Error(errorMsg))
        }
      }).catch((err: Error) => {
        console.error(`[Cart] getCartList failed: ${err.message}`)
        rej(new Error('加载购物车失败，请稍后重试'))
      })
    })
  }

  // PUT /shop/cart/:id —— 修改条目数量（quantity 1-99，超出服务端返回 1001）
  static updateQuantity(id: number, quantity: number): Promise<CartItemModel> {
    return new Promise((res, rej) => {
      httpClient.authRequest(
        `${BASE_URL}/shop/cart/${id}`,
        {
          method: http.RequestMethod.PUT,
          header: { 'Content-type': 'application/json' },
          extraData: JSON.stringify({ quantity: quantity })
        }
      ).then((response: http.HttpResponse) => {
        const root: object = JSON.parse(response.result as string)
        const code: number = CartRepository.readNumber(root, 'code')
        const errorMsg: string = CartRepository.readString(root, 'message')
        if (code === 0) {
          const data = (root as Record<string, object>)['data'] as object
          res(CartRepository.parseCartItem(data))
        } else {
          rej(new Error(errorMsg))
        }
      }).catch((err: Error) => {
        console.error(`[Cart] updateQuantity failed: ${err.message}`)
        rej(new Error('修改数量失败，请稍后重试'))
      })
    })
  }

  // DELETE /shop/cart/:id —— 删除条目（物理删除；条目不存在返回 4401）
  static removeItem(id: number): Promise<void> {
    return new Promise((res, rej) => {
      httpClient.authRequest(
        `${BASE_URL}/shop/cart/${id}`,
        {
          method: http.RequestMethod.DELETE,
          header: { 'Content-type': 'application/json' }
        }
      ).then((response: http.HttpResponse) => {
        const root: object = JSON.parse(response.result as string)
        const code: number = CartRepository.readNumber(root, 'code')
        const errorMsg: string = CartRepository.readString(root, 'message')
        if (code === 0) {
          res()
        } else {
          rej(new Error(errorMsg))
        }
      }).catch((err: Error) => {
        console.error(`[Cart] removeItem failed: ${err.message}`)
        rej(new Error('删除失败，请稍后重试'))
      })
    })
  }

  // ---------- 解析器：服务端 snake_case → 模型 camelCase ----------

  // 购物车条目对象 → CartItemModel
  private static parseCartItem(data: object): CartItemModel {
    return new CartItemModel(
      CartRepository.readNumber(data, 'id'),
      CartRepository.readNumber(data, 'product_id'),
      CartRepository.readString(data, 'name'),
      CartRepository.readString(data, 'cover'),
      CartRepository.readNumber(data, 'price'),
      CartRepository.readNumber(data, 'stock'),
      CartRepository.readString(data, 'spec_text'),
      CartRepository.readNumber(data, 'quantity') > 0 ? CartRepository.readNumber(data, 'quantity') : 1,
      CartRepository.readBoolean(data, 'available'),
      CartRepository.readString(data, 'created_at')
    )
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
    return typeof value === 'boolean' ? value : true
  }
}
