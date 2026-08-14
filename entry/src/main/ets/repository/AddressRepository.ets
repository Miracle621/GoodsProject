import { AddressModel, RegionModel } from '../model/AddressModel'
import { httpClient } from '../common/HttpClient'
import { BASE_URL } from '../common/ApiConfig'
import { http } from '@kit.NetworkKit'

/**
 * 收货地址数据仓库
 *
 * 数据访问层：统一提供收货地址接口的数据源（见 docs/api.md 第 7 章 7.1-7.6）：
 * - GET  /shop/regions/provinces           省级列表（只读）
 * - GET  /shop/regions/cities?province_code 市级列表
 * - GET  /shop/regions/areas?city_code       区县级列表
 * - GET    /shop/addresses                  地址列表（默认在前，无分页）
 * - POST   /shop/addresses                  新增（首个自动设默认）
 * - PUT    /shop/addresses/:id              修改（全量更新）
 * - DELETE /shop/addresses/:id              删除（物理删除）
 * - POST   /shop/addresses/:id/default      设为默认
 *
 * 全部走 httpClient.authRequest（自动携带 token、401 自动刷新重放、滑动续期）。
 * 各方法返回 Promise，snake_case 响应在解析器中映射为模型的 camelCase 字段。
 */
export class AddressRepository {
  // GET /shop/regions/provinces —— 省级列表（31 个，只读）
  static getProvinces(): Promise<RegionModel[]> {
    return AddressRepository.getRegionList(`${BASE_URL}/shop/regions/provinces`)
  }

  // GET /shop/regions/cities?province_code=xxx —— 指定省份的市级列表
  static getCities(provinceCode: string): Promise<RegionModel[]> {
    return AddressRepository.getRegionList(`${BASE_URL}/shop/regions/cities?province_code=${provinceCode}`)
  }

  // GET /shop/regions/areas?city_code=xxx —— 指定城市的区县级列表
  static getAreas(cityCode: string): Promise<RegionModel[]> {
    return AddressRepository.getRegionList(`${BASE_URL}/shop/regions/areas?city_code=${cityCode}`)
  }

  // GET /shop/addresses —— 收货地址列表（默认地址在前，无分页数组）
  static getAddressList(): Promise<AddressModel[]> {
    return new Promise((res, rej) => {
      httpClient.authRequest(
        `${BASE_URL}/shop/addresses`,
        {
          method: http.RequestMethod.GET,
          header: { 'Content-type': 'application/json' }
        }
      ).then((response: http.HttpResponse) => {
        const root: object = JSON.parse(response.result as string)
        const code: number = AddressRepository.readNumber(root, 'code')
        const errorMsg: string = AddressRepository.readString(root, 'message')
        if (code === 0) {
          const data = (root as Record<string, object>)['data']
          const result: AddressModel[] = []
          if (Array.isArray(data)) {
            const arr = data as Array<object>
            for (const item of arr) {
              result.push(AddressRepository.parseAddress(item as object))
            }
          }
          res(result)
        } else {
          rej(new Error(errorMsg))
        }
      }).catch((err: Error) => {
        console.error(`[Address] getAddressList failed: ${err.message}`)
        rej(new Error('加载收货地址失败，请稍后重试'))
      })
    })
  }

  // POST /shop/addresses —— 新增收货地址
  // 字段：name（必填 1-64）/ phone（必填 5-32）/ province、city（必填）/ district（可选）/
  //       detail（必填 1-255）/ is_default（传 1 设为默认）。首个地址自动设为默认。
  static createAddress(address: AddressModel, isDefault: boolean): Promise<AddressModel> {
    return AddressRepository.saveAddress(
      `${BASE_URL}/shop/addresses`,
      http.RequestMethod.POST,
      address,
      isDefault
    )
  }

  // PUT /shop/addresses/:id —— 修改收货地址（全量更新，请求体同新增）
  static updateAddress(address: AddressModel, isDefault: boolean): Promise<AddressModel> {
    return AddressRepository.saveAddress(
      `${BASE_URL}/shop/addresses/${address.id}`,
      http.RequestMethod.PUT,
      address,
      isDefault
    )
  }

  // DELETE /shop/addresses/:id —— 删除收货地址（物理删除；删除默认地址后暂无默认）
  static deleteAddress(id: number): Promise<void> {
    return new Promise((res, rej) => {
      httpClient.authRequest(
        `${BASE_URL}/shop/addresses/${id}`,
        {
          method: http.RequestMethod.DELETE,
          header: { 'Content-type': 'application/json' }
        }
      ).then((response: http.HttpResponse) => {
        const root: object = JSON.parse(response.result as string)
        const code: number = AddressRepository.readNumber(root, 'code')
        const errorMsg: string = AddressRepository.readString(root, 'message')
        if (code === 0) {
          res()
        } else {
          rej(new Error(errorMsg))
        }
      }).catch((err: Error) => {
        console.error(`[Address] deleteAddress failed: ${err.message}`)
        rej(new Error('删除地址失败，请稍后重试'))
      })
    })
  }

  // POST /shop/addresses/:id/default —— 设为默认地址（其他地址取消默认）
  static setDefault(id: number): Promise<AddressModel> {
    return new Promise((res, rej) => {
      httpClient.authRequest(
        `${BASE_URL}/shop/addresses/${id}/default`,
        {
          method: http.RequestMethod.POST,
          header: { 'Content-type': 'application/json' }
        }
      ).then((response: http.HttpResponse) => {
        const root: object = JSON.parse(response.result as string)
        const code: number = AddressRepository.readNumber(root, 'code')
        const errorMsg: string = AddressRepository.readString(root, 'message')
        if (code === 0) {
          const data = (root as Record<string, object>)['data'] as object
          res(AddressRepository.parseAddress(data))
        } else {
          rej(new Error(errorMsg))
        }
      }).catch((err: Error) => {
        console.error(`[Address] setDefault failed: ${err.message}`)
        rej(new Error('设置默认地址失败，请稍后重试'))
      })
    })
  }

  // ---------- 通用请求 ----------

  // GET 行政区划列表（省/市/区县共用，data 为 {code, name} 数组）
  private static getRegionList(url: string): Promise<RegionModel[]> {
    return new Promise((res, rej) => {
      httpClient.authRequest(
        url,
        {
          method: http.RequestMethod.GET,
          header: { 'Content-type': 'application/json' }
        }
      ).then((response: http.HttpResponse) => {
        const root: object = JSON.parse(response.result as string)
        const code: number = AddressRepository.readNumber(root, 'code')
        const errorMsg: string = AddressRepository.readString(root, 'message')
        if (code === 0) {
          const data = (root as Record<string, object>)['data']
          const result: RegionModel[] = []
          if (Array.isArray(data)) {
            const arr = data as Array<object>
            for (const item of arr) {
              result.push(AddressRepository.parseRegion(item as object))
            }
          }
          res(result)
        } else {
          rej(new Error(errorMsg))
        }
      }).catch((err: Error) => {
        console.error(`[Address] getRegionList failed: ${err.message}`)
        rej(new Error('加载行政区划失败，请稍后重试'))
      })
    })
  }

  // POST / PUT 保存地址（新增与修改共用，按 method 区分）
  private static saveAddress(url: string, method: http.RequestMethod,
    address: AddressModel, isDefault: boolean): Promise<AddressModel> {
    return new Promise((res, rej) => {
      httpClient.authRequest(
        url,
        {
          method: method,
          header: { 'Content-type': 'application/json' },
          extraData: JSON.stringify({
            name: address.name,
            phone: address.phone,
            province: address.province,
            city: address.city,
            district: address.district,
            detail: address.detail,
            is_default: isDefault ? 1 : 0
          })
        }
      ).then((response: http.HttpResponse) => {
        const root: object = JSON.parse(response.result as string)
        const code: number = AddressRepository.readNumber(root, 'code')
        const errorMsg: string = AddressRepository.readString(root, 'message')
        if (code === 0) {
          const data = (root as Record<string, object>)['data'] as object
          res(AddressRepository.parseAddress(data))
        } else {
          rej(new Error(errorMsg))
        }
      }).catch((err: Error) => {
        console.error(`[Address] saveAddress failed: ${err.message}`)
        rej(new Error('保存地址失败，请稍后重试'))
      })
    })
  }

  // ---------- 解析器：服务端 snake_case → 模型 camelCase ----------

  // 地址对象 → AddressModel
  private static parseAddress(data: object): AddressModel {
    return new AddressModel(
      AddressRepository.readNumber(data, 'id'),
      AddressRepository.readString(data, 'name'),
      AddressRepository.readString(data, 'phone'),
      AddressRepository.readString(data, 'province'),
      AddressRepository.readString(data, 'city'),
      AddressRepository.readString(data, 'district'),
      AddressRepository.readString(data, 'detail'),
      AddressRepository.readNumber(data, 'is_default') === 1,
      AddressRepository.readString(data, 'created_at')
    )
  }

  // 行政区划项 {code, name} → RegionModel
  private static parseRegion(data: object): RegionModel {
    return new RegionModel(
      AddressRepository.readString(data, 'code'),
      AddressRepository.readString(data, 'name')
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
}
