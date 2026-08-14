import { OrderViewModel } from '../viewmodel/OrderViewModel'
import { OrderModel, OrderItemModel } from '../model/OrderModel'
import { RefreshContainer } from '../components/RefreshContainer'
import { resolveUrl } from '../common/ApiConfig'

/**
 * 订单详情页
 *
 * 数据源约定（仿 GoodsDetailPage.currentGoods）：
 * 入口处（列表点击 / 结算下单成功）先 OrderViewModel.loadDetail() 写入 currentOrder，
 * 再 pushPathByName('OrderDetailPage')。本页直接读取 currentOrder 渲染。
 *
 * 布局：
 * - 上区：下拉刷新 + 内容（状态 / 收货信息 / 商品清单 / 金额 / 快递信息）
 * - 下区：底部固定操作栏（待付款「立即支付」/ 待发货·待收货「确认收货」）
 *   操作栏位于刷新区之外，下拉刷新时保持固定不随内容移动。
 */
@ComponentV2
export struct OrderDetailPage {
  // 共享订单数据源（Index 全局唯一实例）
  @Param order: OrderViewModel = new OrderViewModel()
  // 全局路由栈
  @Param navStack: NavPathStack = new NavPathStack()

  // 当前展示订单：入口已加载 currentOrder，这里兜底（如刷新后清空）从内存取
  private get current(): OrderModel | undefined {
    return this.order.currentOrder
  }

  // 支付：成功后以服务端返回覆盖本地（状态 → 待发货），toast 提示
  private pay(): void {
    const item = this.current
    if (!item || item.pending) {
      return
    }
    item.pending = true
    this.order.payOrder(item.id).then(() => {
      this.getUIContext().getPromptAction().showToast({ message: '支付成功' })
    }).catch((err: Error) => {
      this.getUIContext().getPromptAction().showToast({ message: err.message })
    }).finally(() => {
      item.pending = false
    })
  }

  // 确认收货：二次确认后提交（状态 → 已完成）
  private receipt(): void {
    const item = this.current
    if (!item || item.pending) {
      return
    }
    this.getUIContext().showAlertDialog({
      message: '确认已收到货物吗？',
      title: '确认收货',
      primaryButton: {
        value: '取消',
        action: () => {
        }
      },
      secondaryButton: {
        value: '确认',
        fontColor: Color.Red,
        action: () => {
          item.pending = true
          this.order.confirmReceipt(item.id).then(() => {
            this.getUIContext().getPromptAction().showToast({ message: '已确认收货' })
          }).catch((err: Error) => {
            this.getUIContext().getPromptAction().showToast({ message: err.message })
          }).finally(() => {
            item.pending = false
          })
        }
      }
    })
  }

  build() {
    NavDestination() {
      Column() {
        // 上区：下拉刷新 + 内容（占满操作栏以上空间）
        Column() {
          RefreshContainer({ toastText: '刷新完成' }) {
            if (this.current) {
              Scroll() {
                Column({ space: 10 }) {
                  // 状态区
                  this.StatusCard()
                  // 收货信息
                  this.ReceiverCard()
                  // 快递信息（商家发货后可见）
                  if (this.current!.trackingNo !== '') {
                    this.TrackingCard()
                  }
                  // 商品清单
                  this.GoodsCard()
                  // 金额信息
                  this.AmountCard()
                }
                .width('100%')
                .padding({ left: 12, right: 12, top: 8, bottom: 8 })
              }
              .scrollBar(BarState.Off)
            } else {
              Column() {
                Text('订单数据加载失败')
                  .fontSize(14)
                  .fontColor($r('sys.color.ohos_id_color_text_tertiary'))
              }
              .justifyContent(FlexAlign.Center)
              .width('100%')
              .height('100%')
            }
          }
        }
        .layoutWeight(1)
        .width('100%')

        // 下区：固定底部操作栏（位于刷新区外，下拉刷新不随之移动）
        if (this.current) {
          this.Footer()
        }
      }
      .width('100%')
      .height('100%')
    }
    .title('订单详情')
    .backgroundColor($r('sys.color.ohos_id_color_sub_background'))
  }

  // 状态区：状态文案 + 下单时间
  @Builder
  StatusCard() {
    Row({ space: 12 }) {
      SymbolGlyph($r('sys.symbol.list_square_bill'))
        .fontSize(26)
        .fontColor([this.statusColor(this.current!.status)])
      Column({ space: 4 }) {
        Text(this.current!.statusText)
          .fontSize(18)
          .fontWeight(600)
          .fontColor(this.statusColor(this.current!.status))
        Text(this.formatTime(this.current!.createdAt))
          .fontSize(12)
          .fontColor($r('sys.color.ohos_id_color_text_tertiary'))
      }
      .alignItems(HorizontalAlign.Start)
    }
    .width('100%')
    .padding(14)
    .backgroundColor('#fff')
    .borderRadius(10)
  }

  // 收货信息卡：收货人 + 电话 + 完整地址
  @Builder
  ReceiverCard() {
    Column({ space: 8 }) {
      Row({ space: 12 }) {
        Text('收货信息')
          .fontSize(14)
          .fontWeight(600)
          .fontColor($r('sys.color.ohos_id_color_text_primary'))
        Blank()
        Text(this.current!.receiverText)
          .fontSize(13)
          .fontColor($r('sys.color.ohos_id_color_text_secondary'))
      }
      Text(this.current!.receiverAddr)
        .fontSize(13)
        .fontColor($r('sys.color.ohos_id_color_text_secondary'))
        .maxLines(2)
        .textOverflow({ overflow: TextOverflow.Ellipsis })
        .width('100%')
    }
    .alignItems(HorizontalAlign.Start)
    .width('100%')
    .padding(14)
    .backgroundColor('#fff')
    .borderRadius(10)
  }

  // 快递信息卡：快递公司 + 单号
  @Builder
  TrackingCard() {
    Row({ space: 12 }) {
      Text('快递信息')
        .fontSize(14)
        .fontWeight(600)
        .fontColor($r('sys.color.ohos_id_color_text_primary'))
      Blank()
      Column({ space: 4 }) {
        Text(this.current!.trackingCompany)
          .fontSize(13)
          .fontColor($r('sys.color.ohos_id_color_text_secondary'))
        Text(this.current!.trackingNo)
          .fontSize(13)
          .fontColor($r('sys.color.ohos_id_color_text_secondary'))
      }
      .alignItems(HorizontalAlign.End)
    }
    .width('100%')
    .padding(14)
    .backgroundColor('#fff')
    .borderRadius(10)
  }

  // 商品清单卡：订单明细（快照）
  @Builder
  GoodsCard() {
    Column() {
      Text('商品清单')
        .fontSize(14)
        .fontWeight(600)
        .fontColor($r('sys.color.ohos_id_color_text_primary'))
        .width('100%')

      ForEach(this.current!.items, (item: OrderItemModel) => {
        Row({ space: 10 }) {
          if (item.cover !== '') {
            Image(resolveUrl(item.cover))
              .width(56)
              .height(56)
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
            .width(56)
            .height(56)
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
          }
          .alignItems(HorizontalAlign.Start)
          .layoutWeight(1)
          Text(`￥${item.price}`)
            .fontSize(14)
            .fontColor($r('sys.color.ohos_id_color_text_primary'))
          Text(`×${item.quantity}`)
            .fontSize(13)
            .fontColor($r('sys.color.ohos_id_color_text_secondary'))
        }
        .width('100%')
        .padding({ top: 10, bottom: 10 })
        .border({ width: { bottom: 1 }, color: '#F7F8FA' })
      }, (item: OrderItemModel) => `${item.productId}_${item.specText}`)
    }
    .width('100%')
    .padding(14)
    .backgroundColor('#fff')
    .borderRadius(10)
  }

  // 金额信息卡：订单号 + 商品总额
  @Builder
  AmountCard() {
    Column({ space: 8 }) {
      Row() {
        Text('订单编号')
          .fontSize(13)
          .fontColor($r('sys.color.ohos_id_color_text_secondary'))
        Blank()
        Text(this.current!.orderNo)
          .fontSize(13)
          .fontColor($r('sys.color.ohos_id_color_text_secondary'))
      }
      .width('100%')
      Row() {
        Text('商品总额')
          .fontSize(13)
          .fontColor($r('sys.color.ohos_id_color_text_secondary'))
        Blank()
        Text(`￥${this.current!.totalAmount}`)
          .fontSize(16)
          .fontWeight(600)
          .fontColor(Color.Blue)
      }
      .width('100%')
    }
    .width('100%')
    .padding(14)
    .backgroundColor('#fff')
    .borderRadius(10)
  }

  // 底部操作栏：待付款支付 / 待发货·待收货确认收货
  @Builder
  Footer() {
    Row({ space: 10 }) {
      Blank()
      if (this.current!.isPendingPay) {
        Button('立即支付')
          .height(40)
          .fontSize(15)
          .fontColor('#fff')
          .backgroundColor('#E84E4E')
          .enabled(!this.current!.pending)
          .onClick(() => {
            this.pay()
          })
      }
      if (this.current!.canReceipt) {
        Button('确认收货')
          .height(40)
          .fontSize(15)
          .fontColor('#E84E4E')
          .backgroundColor('#fff')
          .border({ width: 1, color: '#E84E4E' })
          .enabled(!this.current!.pending)
          .onClick(() => {
            this.receipt()
          })
      }
    }
    .width('100%')
    .height(56)
    .padding({ left: 12, right: 12 })
    .backgroundColor('#fff')
    .border({ width: { top: 1 }, color: '#EEE' })
  }

  // 状态文案颜色
  private statusColor(status: number): string {
    switch (status) {
      case 1:
        return '#E84E4E' // 待付款：红
      case 2:
        return '#4A90D9' // 待发货：蓝
      case 3:
        return '#E6A23C' // 待收货：橙
      default:
        return '#909399' // 已完成/其他：灰
    }
  }

  private formatTime(t: string): string {
    if (!t) {
      return ''
    }
    return t.replace('T', ' ').slice(0, 19)
  }
}
