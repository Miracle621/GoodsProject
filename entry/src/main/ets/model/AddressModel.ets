/**
 * 收货地址模型
 *
 * 与服务端收货地址接口（7.2 GET /shop/addresses）返回的 AddressVO 对齐：
 * - 列表接口无分页，返回当前用户全部地址（默认地址在前）
 * - is_default 为 1 表示默认地址
 *
 * 行政区划（7.1）返回的 { code, name } 结构用 RegionModel 表达，
 * 省 / 市 / 区县三级共用同一结构，仅含义不同（province / city / district）。
 */

@ObservedV2
export class AddressModel {
  id: number = 0           // 收货地址 ID（PUT/DELETE/设默认的路径参数）
  name: string = ''        // 收货人（1-64 字符）
  phone: string = ''       // 手机号（5-32 字符）
  province: string = ''    // 省
  city: string = ''        // 市
  district: string = ''    // 区县（可空）
  detail: string = ''      // 详细地址（1-255 字符）
  @Trace isDefault: boolean = false // 是否默认地址（is_default=1）
  @Trace pending: boolean = false   // 操作请求在途（设默认/删除防连点）
  createdAt: string = ''   // 创建时间（RFC3339）

  constructor(id: number = 0, name: string = '', phone: string = '', province: string = '',
    city: string = '', district: string = '', detail: string = '', isDefault: boolean = false,
    createdAt: string = '') {
    this.id = id
    this.name = name
    this.phone = phone
    this.province = province
    this.city = city
    this.district = district
    this.detail = detail
    this.isDefault = isDefault
    this.createdAt = createdAt
  }

  /** 省市区拼接：如 "广东省深圳市南山区"（district 为空时省略） */
  get regionText(): string {
    let text = `${this.province}${this.city}`
    if (this.district !== '') {
      text += this.district
    }
    return text
  }

  /** 完整地址：省市区 + 详细地址 */
  get fullAddress(): string {
    const region = this.regionText
    return region === '' ? this.detail : `${region}${this.detail}`
  }
}

/**
 * 行政区划项（7.1 返回 { code, name }）
 * 省列表 / 市列表 / 区县列表均为此结构。
 */
export class RegionModel {
  code: string = ''  // 行政区划代码（如 44 / 4403 / 440303）
  name: string = ''  // 名称（如 广东省 / 深圳市 / 南山区）

  constructor(code: string = '', name: string = '') {
    this.code = code
    this.name = name
  }
}
