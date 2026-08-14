import { CartViewModel } from '../viewmodel/CartViewModel'
import { AddressViewModel } from '../viewmodel/AddressViewModel'
import { OrderViewModel } from '../viewmodel/OrderViewModel'
import { CartItemModel } from '../model/CartItemModel'
import { AddressModel } from '../model/AddressModel'
import { RefreshContainer } from '../components/RefreshContainer'
import { resolveUrl } from '../common/ApiConfig'

/**
 * 订单确认页（购物车勾选「去结算」/ 详情页「立即购买」入口）
 *
 * - 地址卡片：展示当前选中收货地址，点击弹半屏切换（数据来自共享 AddressViewModel）
 * - 商品清单：购物车勾选的有效条目（CartViewModel.selectedItems）
 * - 底部：合计金额 + 「提交订单」→ POST /shop/orders 下单
 *
 * 下单成功后：服务端已删除已下单购物车项 → cart.loadCart() 同步；
 * 新订单写入 OrderViewModel.currentOrder → 跳转 OrderDetailPage 展示待付款状态。
 */
@ComponentV2
export struct CheckoutPage {
  // 共享数据源实例（Index 全局唯一，均与购物车/地址/订单页同一实例）
  @Param cart: CartViewModel = new CartViewModel()
  @Param address: AddressViewModel = new AddressViewModel()
  @Param order: OrderViewModel = new OrderViewModel()
  // 全局路由栈
  @Param navStack: NavPathStack = new NavPathStack()

  @Local showAddressSheet: boolean = false // 地址选择半屏开关
  @Local selectedAddressId: number = 0     // 当前选中地址 ID（0 表示未选/无地址）
  @Local submitting: boolean = false       // 提交订单在途，防连点

  aboutToAppear(): void {
    // 进入时确保地址已加载；无地址时 selectedAddressId 保持 0（提交前引导先新增）
    this.address.loadAddresses()
  }

  // 当前选中地址对象（selectedAddressId 匹配，无则 undefined）
  private get selectedAddress(): AddressModel | undefined {
    return this.address.items.find((a: AddressModel) => a.id === this.selectedAddressId)
  }

  // 打开地址选择半屏：默认选中项兜底为默认地址
  private openAddressSheet(): void {
    if (this.selectedAddressId === 0) {
      const def = this.address.defaultAddress
      if (def) {
        this.selectedAddressId = def.id
      }
    }
    this.showAddressSheet = true
  }

  // 提交订单：校验地址 → 收集勾选条目 id → 下单 → 同步购物车 → 跳订单详情
  private submitOrder(): void {
    if (this.submitting) {
      return
    }
    if (this.selectedAddressId === 0 || !this.selectedAddress) {
      this.getUIContext().getPromptAction().showToast({ message: '请先选择收货地址' })
      return
    }
    const ids: number[] = this.cart.selectedItems.map((i: CartItemModel) => i.id)
    if (ids.length === 0) {
      this.getUIContext().getPromptAction().showToast({ message: '没有可结算的商品' })
      return
    }
    this.submitting = true
    this.order.createOrder(ids, this.selectedAddressId).then(() => {
      // 服务端已删除已下单条目，重拉购物车同步数量/角标
      this.cart.loadCart()
      this.getUIContext().getPromptAction().showToast({ message: '下单成功' })
      this.navStack.pushPathByName('OrderDetailPage', null)
    }).catch((err: Error) => {
      this.getUIContext().getPromptAction().showToast({ message: err.message })
    }).finally(() => {
      this.submitting = false
    })
  }

  build() {
    NavDestination() {
      Column() {
        // 上区：下拉刷新 + 内容（地址 / 商品清单）
        Column() {
          RefreshContainer({ toastText: '刷新完成' }) {
            Scroll() {
              Column({ space: 10 }) {
                // 地址卡片
                this.AddressCard()
                // 商品清单
                this.GoodsCard()
              }
              .width('100%')
              .padding({ left: 12, right: 12, top: 8, bottom: 8 })
            }
            .scrollBar(BarState.Off)
          }
        }
        .layoutWeight(1)
        .width('100%')

        // 下区：固定底部合计 + 提交订单（位于刷新区外，下拉刷新不随之移动）
        this.Footer()
      }
      .width('100%')
      .height('100%')
    }
    .title('确认订单')
    .backgroundColor($r('sys.color.ohos_id_color_sub_background'))
  }

  // 地址卡片：显示收货人/电话/完整地址；点击弹选择半屏；无地址引导新增
  @Builder
  AddressCard() {
    Row() {
      if (this.selectedAddress) {
        Column({ space: 6 }) {
          Row({ space: 8 }) {
            Text(this.selectedAddress.name)
              .fontSize(15)
              .fontWeight(600)
              .fontColor($r('sys.color.ohos_id_color_text_primary'))
            Text(this.selectedAddress.phone)
              .fontSize(13)
              .fontColor($r('sys.color.ohos_id_color_text_secondary'))
            if (this.selectedAddress.isDefault) {
              Text('默认')
                .fontSize(10)
                .fontColor('#E84E4E')
                .backgroundColor('#FDEBEB')
                .borderRadius(4)
                .padding({ left: 5, right: 5, top: 1, bottom: 1 })
            }
          }
          Text(this.selectedAddress.fullAddress)
            .fontSize(13)
            .fontColor($r('sys.color.ohos_id_color_text_secondary'))
            .maxLines(2)
            .textOverflow({ overflow: TextOverflow.Ellipsis })
        }
        .alignItems(HorizontalAlign.Start)
        .layoutWeight(1)
      } else {
        Row({ space: 8 }) {
          SymbolGlyph($r('sys.symbol.map_badge_local'))
            .fontSize(24)
            .fontColor(['#E84E4E'])
          Text(this.address.items.length === 0 ? '请先新增收货地址' : '请选择收货地址')
            .fontSize(15)
            .fontColor($r('sys.color.ohos_id_color_text_secondary'))
        }
        .layoutWeight(1)
      }
      SymbolGlyph($r('sys.symbol.chevron_right'))
        .fontSize(14)
        .fontColor(['#C0C4CC'])
    }
    .width('100%')
    .padding(14)
    .backgroundColor('#fff')
    .borderRadius(10)
    .onClick(() => {
      this.openAddressSheet()
    })
    .bindSheet($$this.showAddressSheet, this.AddressSheetBuilder(), {
      height: SheetSize.MEDIUM,
      dragBar: true,
      showClose: true,
      title: { title: '选择收货地址' },
      backgroundColor: Color.White,
      onWillDisappear: () => {
        this.showAddressSheet = false
      }
    })
  }

  // 商品清单卡片：勾选条目列表（名称/规格/单价/数量）
  @Builder
  GoodsCard() {
    Column() {
      Row() {
        Text('商品清单')
          .fontSize(15)
          .fontWeight(600)
          .fontColor($r('sys.color.ohos_id_color_text_primary'))
        Blank()
        Text(`共 ${this.cart.selectedCount} 件`)
          .fontSize(12)
          .fontColor($r('sys.color.ohos_id_color_text_tertiary'))
      }
      .width('100%')

      List({ space: 10 }) {
        ForEach(this.cart.selectedItems, (item: CartItemModel) => {
          ListItem() {
            this.GoodsRow(item)
          }
        }, (item: CartItemModel) => item.id.toString())
      }
      .scrollBar(BarState.Off)
      .margin({ top: 10 })
      .layoutWeight(1)
    }
    .width('100%')
    .padding(14)
    .backgroundColor('#fff')
    .borderRadius(10)
  }

  // 单个商品行：封面 + 名称/规格 + 单价×数量
  @Builder
  GoodsRow(item: CartItemModel) {
    Row({ space: 10 }) {
      if (item.cover !== '') {
        Image(resolveUrl(item.cover))
          .width(60)
          .height(60)
          .objectFit(ImageFit.Cover)
          .borderRadius(6)
      } else {
        Column() {
          Text(item.name)
            .fontColor('#fff')
            .fontSize(10)
            .maxLines(2)
            .textOverflow({ overflow: TextOverflow.Ellipsis })
        }
        .justifyContent(FlexAlign.Center)
        .width(60)
        .height(60)
        .backgroundColor('#4A90D9')
        .borderRadius(6)
      }

      Column({ space: 4 }) {
        Text(item.name)
          .fontSize(14)
          .fontColor($r('sys.color.ohos_id_color_text_primary'))
          .maxLines(1)
          .textOverflow({ overflow: TextOverflow.Ellipsis })
        if (item.specText !== '') {
          Text(item.specText)
            .fontSize(11)
            .fontColor($r('sys.color.ohos_id_color_text_tertiary'))
            .maxLines(1)
            .textOverflow({ overflow: TextOverflow.Ellipsis })
        }
        Text(`￥${item.price} × ${item.quantity}`)
          .fontSize(13)
          .fontColor($r('sys.color.ohos_id_color_text_secondary'))
      }
      .alignItems(HorizontalAlign.Start)
      .layoutWeight(1)
    }
    .width('100%')
  }

  // 底部合计栏：合计金额 + 提交订单
  @Builder
  Footer() {
    Row() {
      Row({ space: 4 }) {
        Text('合计：')
          .fontSize(14)
          .fontColor($r('sys.color.ohos_id_color_text_secondary'))
        Text(`￥${this.cart.totalPrice}`)
          .fontSize(18)
          .fontColor(Color.Blue)
          .fontWeight(700)
      }
      Blank()
      Button('提交订单')
        .height(40)
        .fontSize(15)
        .fontColor('#fff')
        .backgroundColor('#E84E4E')
        .enabled(!this.submitting)
        .onClick(() => {
          this.submitOrder()
        })
    }
    .width('100%')
    .height(56)
    .padding({ left: 12, right: 12 })
    .backgroundColor('#fff')
    .border({ width: { top: 1 }, color: '#EEE' })
  }

  // 地址选择半屏内容：可点击切换的地址列表
  @Builder
  AddressSheetBuilder() {
    Column() {
      if (this.address.items.length === 0) {
        Column() {
          Text('暂无收货地址')
            .fontSize(14)
            .fontColor($r('sys.color.ohos_id_color_text_tertiary'))
          Button('去新增地址')
            .fontSize(13)
            .fontColor('#fff')
            .backgroundColor('#E84E4E')
            .height(34)
            .margin({ top: 12 })
            .onClick(() => {
              this.showAddressSheet = false
              this.address.editingAddress = new AddressModel()
              this.navStack.pushPathByName('AddressEditPage', null)
            })
        }
        .justifyContent(FlexAlign.Center)
        .layoutWeight(1)
        .width('100%')
      } else {
        List({ space: 8 }) {
          ForEach(this.address.items, (item: AddressModel) => {
            ListItem() {
              this.SelectableAddressRow(item)
            }
          }, (item: AddressModel) => item.id.toString())
        }
        .layoutWeight(1)
        .width('100%')
        .scrollBar(BarState.Off)
      }
    }
    .width('100%')
    .height('100%')
    .padding({ left: 12, right: 12, top: 8, bottom: 12 })
  }

  // 可选择地址行：选中态高亮 + 勾选标识，点击选中并关闭
  @Builder
  SelectableAddressRow(item: AddressModel) {
    Row() {
      Column({ space: 4 }) {
        Row({ space: 8 }) {
          Text(item.name)
            .fontSize(15)
            .fontColor($r('sys.color.ohos_id_color_text_primary'))
            .fontWeight(500)
          Text(item.phone)
            .fontSize(12)
            .fontColor($r('sys.color.ohos_id_color_text_tertiary'))
          if (item.isDefault) {
            Text('默认')
              .fontSize(10)
              .fontColor('#E84E4E')
              .backgroundColor('#FDEBEB')
              .borderRadius(4)
              .padding({ left: 5, right: 5, top: 1, bottom: 1 })
          }
        }
        Text(item.fullAddress)
          .fontSize(12)
          .fontColor($r('sys.color.ohos_id_color_text_secondary'))
          .maxLines(2)
          .textOverflow({ overflow: TextOverflow.Ellipsis })
      }
      .alignItems(HorizontalAlign.Start)
      .layoutWeight(1)

      if (item.id === this.selectedAddressId) {
        Text('✓')
          .fontSize(18)
          .fontColor('#E84E4E')
          .fontWeight(600)
      }
    }
    .width('100%')
    .padding(12)
    .backgroundColor(item.id === this.selectedAddressId ? '#FFF5F5' : '#F7F8FA')
    .borderRadius(10)
    .border({
      width: 1,
      color: item.id === this.selectedAddressId ? '#E84E4E' : 'transparent'
    })
    .onClick(() => {
      this.selectedAddressId = item.id
      this.showAddressSheet = false
    })
  }
}
