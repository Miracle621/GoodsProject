import { AddressModel } from '../model/AddressModel'
import { AddressRepository } from '../repository/AddressRepository'
import { getAccessToken } from '../common/ApiConfig'

/**
 * 收货地址视图模型
 *
 * 集中管理收货地址簿（7.2-7.6）的列表数据与业务操作，供地址列表页、
 * 地址编辑页与结算页（选地址）共享使用（Index 全局唯一实例）。
 *
 * 数据以服务端为准：增删改/设默认均直接调用接口，列表加载自 GET /shop/addresses，
 * 同一账号在任意设备/重启后数据保持一致。
 *
 * 状态通过 @ObservedV2 + @Trace 管理，视图可实时响应列表变化。
 */
@ObservedV2
export class AddressViewModel {
  @Trace items: AddressModel[] = [] // 地址列表（服务端返回，默认地址在前）
  @Trace loading: boolean = false   // 列表加载中（首屏/下拉刷新，防重入）
  @Trace errorMsg: string = ''      // 最近一次错误信息（View 用它 toast）
  // 编辑页数据源（仿 GoodsDetailPage.currentGoods 约定）：
  // 列表页「新增/编辑」时先写入再 pushPathByName('AddressEditPage')，编辑页读取渲染
  @Trace editingAddress: AddressModel = new AddressModel()

  constructor() {
    // 开屏已登录时自动拉取地址（与 HomeViewModel 开屏加载同一约定）
    if (getAccessToken() !== '') {
      this.loadAddresses()
    }
  }

  /**
   * 拉取地址列表（首屏 / 下拉刷新 / 地址增删改成功后调用）
   * 成功后整体替换 items，同时清空错误信息。
   */
  loadAddresses(): void {
    if (this.loading) {
      return
    }
    this.loading = true
    this.errorMsg = ''
    AddressRepository.getAddressList().then((list: AddressModel[]) => {
      this.items = list
    }).catch((err: Error) => {
      this.errorMsg = err.message
    }).finally(() => {
      this.loading = false
    })
  }

  /**
   * 当前默认地址（结算页默认选中项）：取 isDefault 的第一个，无则取首个地址
   */
  get defaultAddress(): AddressModel | undefined {
    if (this.items.length === 0) {
      return undefined
    }
    const def = this.items.find((a: AddressModel) => a.isDefault)
    return def !== undefined ? def : this.items[0]
  }

  /**
   * 新增地址：调服务端成功后重拉列表（首个自动设默认、默认互斥逻辑在服务端）
   *
   * @param address   表单数据（不含 id / isDefault 的创建态）
   * @param isDefault 是否设为默认（is_default=1，服务端同时取消其他默认）
   */
  addAddress(address: AddressModel, isDefault: boolean): Promise<AddressModel> {
    return AddressRepository.createAddress(address, isDefault).then((created: AddressModel) => {
      this.loadAddresses()
      return created
    }).catch((err: Error) => {
      this.errorMsg = err.message
      throw err
    })
  }

  /**
   * 修改地址：调服务端成功后重拉列表
   *
   * @param address   表单数据（含 id 的编辑态）
   * @param isDefault 是否设为默认
   */
  updateAddress(address: AddressModel, isDefault: boolean): Promise<AddressModel> {
    return AddressRepository.updateAddress(address, isDefault).then((updated: AddressModel) => {
      this.loadAddresses()
      return updated
    }).catch((err: Error) => {
      this.errorMsg = err.message
      throw err
    })
  }

  /**
   * 删除地址：调服务端成功后移除本地列表项
   *
   * @param id 地址 ID
   */
  removeAddress(id: number): Promise<void> {
    return AddressRepository.deleteAddress(id).then(() => {
      this.items = this.items.filter((a: AddressModel) => a.id !== id)
    }).catch((err: Error) => {
      this.errorMsg = err.message
      throw err
    })
  }

  /**
   * 设为默认地址：请求在途标记防连点，成功后重拉列表（服务端已同步其他地址取消默认）
   *
   * @param id 地址 ID
   */
  setDefault(id: number): void {
    const address = this.items.find((a: AddressModel) => a.id === id)
    if (!address || address.pending) {
      return
    }
    address.pending = true
    AddressRepository.setDefault(id).then(() => {
      // 以服务端为准：默认地址已切换，直接重拉同步全部 isDefault
      this.loadAddresses()
    }).catch((err: Error) => {
      this.errorMsg = err.message
    }).finally(() => {
      address.pending = false
    })
  }

  /**
   * 清空内存列表（登出 / 会话过期时调用，服务端数据不动，下次登录重新拉取）
   */
  clear(): void {
    this.items = []
    this.errorMsg = ''
  }
}
