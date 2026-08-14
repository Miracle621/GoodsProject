import { OrderViewModel } from '../viewmodel/OrderViewModel'
import { OrderModel } from '../model/OrderModel'
import { RefreshContainer } from '../components/RefreshContainer'
import { resolveUrl } from '../common/ApiConfig'

/**
 * 我的订单列表页（「我的」→ 查看订单）
 *
 * - 顶部状态 Tab：全部 / 待付款 / 待发货 / 待收货 / 已完成（切换触发重拉第 1 页）
 * - 订单卡片：状态文案 + 商品缩略图首行 + 合计金额 + 按状态显示操作按钮
 * - 下拉刷新（重拉第 1 页）+ 上滑分页加载（仿 FeedViewModel）
 * - 点击卡片：OrderViewModel.loadDetail() 写入 currentOrder 后跳转详情页
 *
 * 操作按钮：
 * - 待付款：立即支付（POST pay → 待发货）
 * - 待发货/待收货：确认收货（POST receipt → 已完成）
 */
@ComponentV2
export struct OrderListPage {
  // 共享订单数据源（Index 全局唯一实例，与详情页/结算页共享）
  @Param order: OrderViewModel = new OrderViewModel()
  // 全局路由栈
  @Param navStack: NavPathStack = new NavPathStack()

  // 状态 Tab 配置：0 全部 + 1-4 订单状态
  private statusTabs: number[] = [0, 1, 2, 3, 4]

  aboutToAppear(): void {
    // 每次进入刷新（结算/支付等操作后保证最新）；切换 Tab 由 Tab 自身 onSelected 触发
    this.order.loadFirstPage()
  }

  // 点击订单卡片：拉取详情写入 currentOrder 后跳详情页（仿 CartPage.goGoodsDetail）
  private goDetail(item: OrderModel): void {
    this.order.loadDetail(item.id).then(() => {
      this.navStack.pushPathByName('OrderDetailPage', null)
    }).catch(() => {
      // 订单不存在/已删除（4402）时保持停留
    })
  }

  // 支付：成功后 toast + 刷新当前列表（状态机已推进）
  private pay(item: OrderModel): void {
    item.pending = true
    this.order.payOrder(item.id).then(() => {
      this.getUIContext().getPromptAction().showToast({ message: '支付成功' })
    }).catch((err: Error) => {
      this.getUIContext().getPromptAction().showToast({ message: err.message })
    }).finally(() => {
      item.pending = false
    })
  }

  // 确认收货：二次确认后提交
  private receipt(item: OrderModel): void {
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
      RefreshContainer({
        toastText: '刷新完成',
        onRefresh: () => {
          this.order.loadFirstPage()
        }
      }) {
        Column() {
          // 状态 Tab
          this.StatusTabs()
          if (this.order.orders.length === 0) {
            this.EmptyView()
          } else {
            List({ space: 10 }) {
              ForEach(this.order.orders, (item: OrderModel) => {
                ListItem() {
                  this.OrderCard(item)
                }
              }, (item: OrderModel) => item.id.toString())
            }
            .layoutWeight(1)
            .width('100%')
            .scrollBar(BarState.Off)
            .padding({ left: 12, right: 12, top: 8, bottom: 8 })
            // 触底加载更多
            .onReachEnd(() => {
              this.order.loadMore()
            })
          }
        }
        .width('100%')
        .height('100%')
      }
    }
    .title('我的订单')
    .backgroundColor($r('sys.color.ohos_id_color_sub_background'))
  }

  // 状态 Tab 栏
  @Builder
  StatusTabs() {
    Tabs({ barPosition: BarPosition.Start, index: this.currentTabIndex() }) {
      ForEach(this.statusTabs, (status: number) => {
        TabContent() {
        }
        .tabBar(this.tabLabel(status))
      }, (status: number) => status.toString())
    }
    .scrollable(false)
    .onChange((index: number) => {
      this.order.switchStatus(this.statusTabs[index])
    })
    .height(44)
    .width('100%')
  }

  // Tab 文案
  private statusName(status: number): string {
    switch (status) {
      case 1:
        return '待付款'
      case 2:
        return '待发货'
      case 3:
        return '待收货'
      case 4:
        return '已完成'
      default:
        return '全部'
    }
  }

  // 当前 Tab 索引：从当前筛选状态映射到 statusTabs 下标
  private currentTabIndex(): number {
    const idx = this.statusTabs.indexOf(this.order.status)
    return idx >= 0 ? idx : 0
  }

  @Builder
  tabLabel(status: number) {
    Text(this.statusName(status))
      .fontSize(14)
      .fontColor(this.order.status === status ? '#E84E4E' : $r('sys.color.ohos_id_color_text_secondary'))
      .fontWeight(this.order.status === status ? 600 : 400)
      .width('100%')
      .height(44)
      .textAlign(TextAlign.Center)
  }

  // 空订单占位
  @Builder
  EmptyView() {
    Column({ space: 14 }) {
      SymbolGlyph($r('sys.symbol.list_square_bill'))
        .fontSize(64)
        .fontColor(['#D5D9E0'])
      Text('暂无相关订单')
        .fontSize(14)
        .fontColor($r('sys.color.ohos_id_color_text_tertiary'))
    }
    .justifyContent(FlexAlign.Center)
    .layoutWeight(1)
    .width('100%')
  }

  // 订单卡片：状态 + 商品首行（缩略图/名称/规格/数量）+ 合计 + 操作按钮
  @Builder
  OrderCard(item: OrderModel) {
    Column() {
      // 头部：订单号 + 状态
      Row() {
        Text(`订单号 ${item.orderNo}`)
          .fontSize(12)
          .fontColor($r('sys.color.ohos_id_color_text_tertiary'))
          .maxLines(1)
          .textOverflow({ overflow: TextOverflow.Ellipsis })
          .layoutWeight(1)
        Text(item.statusText)
          .fontSize(13)
          .fontWeight(500)
          .fontColor(this.statusColor(item.status))
      }
      .width('100%')
      .padding({ bottom: 10 })
      .border({ width: { bottom: 1 }, color: '#F1F3F5' })

      // 商品首行（展示第一个明细，其余折叠为「等 n 件」）
      if (item.items.length > 0) {
        this.FirstGoodsRow(item)
      }

      // 合计 + 操作按钮
      Row() {
        Text(`合计：￥${item.totalAmount}`)
          .fontSize(13)
          .fontColor($r('sys.color.ohos_id_color_text_secondary'))
          .layoutWeight(1)
        // 待付款：立即支付
        if (item.isPendingPay) {
          Button('立即支付')
            .height(30)
            .fontSize(13)
            .fontColor('#fff')
            .backgroundColor('#E84E4E')
            .enabled(!item.pending)
            .onClick(() => {
              this.pay(item)
            })
        }
        // 待发货/待收货：确认收货
        if (item.canReceipt) {
          Button('确认收货')
            .height(30)
            .fontSize(13)
            .fontColor('#E84E4E')
            .backgroundColor('#fff')
            .border({ width: 1, color: '#E84E4E' })
            .enabled(!item.pending)
            .onClick(() => {
              this.receipt(item)
            })
        }
      }
      .width('100%')
      .padding({ top: 10 })
      .border({ width: { top: 1 }, color: '#F1F3F5' })
    }
    .width('100%')
    .padding(14)
    .backgroundColor('#fff')
    .borderRadius(10)
    .onClick(() => {
      this.goDetail(item)
    })
  }
  // 商品首行内容：展示订单第一个明细的缩略图/名称/规格，其余折叠为「等 n 件」
  @Builder
  FirstGoodsRow(item: OrderModel) {
    Row({ space: 10 }) {
      if (item.items[0].cover !== '') {
        Image(resolveUrl(item.items[0].cover))
          .width(56)
          .height(56)
          .objectFit(ImageFit.Cover)
          .borderRadius(6)
      } else {
        Column() {
          Text(item.items[0].name)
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
        Text(item.items[0].name)
          .fontSize(14)
          .fontColor($r('sys.color.ohos_id_color_text_primary'))
          .maxLines(1)
          .textOverflow({ overflow: TextOverflow.Ellipsis })
        if (item.items[0].specText !== '') {
          Text(item.items[0].specText)
            .fontSize(11)
            .fontColor($r('sys.color.ohos_id_color_text_tertiary'))
            .maxLines(1)
            .textOverflow({ overflow: TextOverflow.Ellipsis })
        }
        Text(item.items.length > 1 ? `等 ${item.items.length} 件商品` : `共 ${this.totalQuantity(item)} 件`)
          .fontSize(11)
          .fontColor($r('sys.color.ohos_id_color_text_tertiary'))
      }
      .alignItems(HorizontalAlign.Start)
      .layoutWeight(1)
    }
    .width('100%')
    .padding({ top: 10, bottom: 10 })
  }

  // 明细总件数（卡片「共 n 件」展示）
  private totalQuantity(item: OrderModel): number {
    let count: number = 0
    for (const it of item.items) {
      count += it.quantity
    }
    return count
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
}
