import { CartViewModel } from '../viewmodel/CartViewModel'
import { HomeViewModel } from '../viewmodel/HomeViewModel'
import { CartItemModel } from '../model/CartItemModel'
import { RefreshContainer } from '../components/RefreshContainer'
import { resolveUrl } from '../common/ApiConfig'

/**
 * 购物车页（底部 Tab「购物车」内容）
 *
 * 数据由全局共享的 CartViewModel 驱动（与商品详情页半屏 CartSheet 同一实例）：
 * - 空购物车：占位图标 + 文案 + 「去逛逛」按钮（切回首页 Tab）
 * - 商品列表：勾选 + 封面 + 名称 + 规格文案 + 单价 + 数量加减器 + 删除；
 *   失效商品（available=false）置灰展示并提示「移除」
 * - 点击条目：跳转商品详情页（数据不在首页列表时从服务端拉取）
 * - 底部结算栏：全选 + 合计金额/件数 + 「去结算」（跳转订单确认页 CheckoutPage）
 *
 * 所有增删改直接调用 CartViewModel 的业务方法，@Trace 驱动界面实时刷新。
 */
@ComponentV2
export struct CartPage {
  // 共享购物车数据源（与 Index / 详情页半屏同一实例）
  @Param cart: CartViewModel = new CartViewModel()
  // 共享首页数据源（跳转商品详情页用其 currentGoods / loadGoodsDetail）
  @Param goods: HomeViewModel = new HomeViewModel()
  // 全局路由栈（跳转详情页）
  @Param navStack: NavPathStack = new NavPathStack()
  // 空购物车「去逛逛」：由 Index 注入，切回首页 Tab
  @Param onGoHome: () => void = () => {
  }

  // 点击条目跳转商品详情页：优先复用首页列表数据，找不到则从服务端拉取（浏览量 +1）
  private goGoodsDetail(item: CartItemModel): void {
    this.goods.findGoodsById(item.productId)
    if (this.goods.currentGoods === null) {
      // 首页列表无此商品（如购物车来自历史加购），走详情接口兜底拉取
      this.goods.loadGoodsDetail(item.productId).then(() => {
        this.navStack.pushPathByName('GoodsDetailPage', null)
      }).catch(() => {
        // 商品已下架/删除时保持停留在购物车，不跳转
      })
      return
    }
    this.navStack.pushPathByName('GoodsDetailPage', null)
  }

  build() {
    Column() {
      // 上区：下拉刷新 + 购物车列表
      Column() {
        RefreshContainer({
          toastText: '刷新完成',
          bgc: $r('sys.color.color_sidebarcontainer_sub_bg'),
          onRefresh: () => {
            // 下拉刷新：重新拉取服务端购物车
            this.cart.loadCart()
          }
        }) {
          if (this.cart.items.length === 0) {
            // 空购物车占位
            this.EmptyView()
          } else {
            // 商品列表
            List({ space: 10 }) {
              ForEach(this.cart.items, (item: CartItemModel) => {
                ListItem() {
                  this.CartItemRow(item)
                }
              }, (item: CartItemModel) => item.id.toString())
            }
            .layoutWeight(1)
            .width('100%')
            .scrollBar(BarState.Off)
            .padding({ left: 12, right: 12, top: 8, bottom: 8 })
          }
        }
      }
      .layoutWeight(1)
      .width('100%')

      // 下区：固定底部结算栏（位于刷新区外，下拉刷新不随之移动）
      if (this.cart.items.length > 0) {
        this.Footer()
      }
    }
    .width('100%')
    .height('100%')
  }

  // 空购物车占位：图标 + 文案 + 去逛逛
  @Builder
  EmptyView() {
    Column({ space: 14 }) {
      SymbolGlyph($r('sys.symbol.cart'))
        .fontSize(64)
        .fontColor(['#D5D9E0'])
      Text('购物车还是空的，快去挑选心仪的商品吧')
        .fontSize(14)
        .fontColor($r('sys.color.ohos_id_color_text_tertiary'))
      Button('去逛逛')
        .fontSize(14)
        .fontColor('#fff')
        .backgroundColor('#4A90D9')
        .height(36)
        .onClick(() => {
          // 切回首页 Tab 继续浏览
          this.onGoHome()
        })
    }
    .justifyContent(FlexAlign.Center)
    .width('100%')
    .height('100%')
  }

  // 单个购物车条目
  @Builder
  CartItemRow(item: CartItemModel) {
    Row({ space: 10 }) {
      // 勾选框：仅有效商品可勾选
      Checkbox()
        .select(item.selected)
        .selectedColor('#E84E4E')
        .enabled(item.available)
        .onChange((isChecked: boolean) => {
          if (isChecked !== item.selected) {
            this.cart.toggleSelect(item.id)
          }
        })

      if (item.available) {
        // ---- 有效商品：封面 + 信息 + 数量器 + 删除 ----
        this.ValidItemContent(item)
      } else {
        // ---- 失效商品：置灰展示 + 移除 ----
        this.InvalidItemContent(item)
      }
    }
    .width('100%')
    .padding(12)
    .backgroundColor('#fff')
    .borderRadius(10)
  }

  // 有效商品内容区：封面 + 名称/规格/价格 + 数量加减器 + 删除
  @Builder
  ValidItemContent(item: CartItemModel) {
    // 封面图：优先封面，空则显示占位色块
    if (item.cover !== '') {
      Image(resolveUrl(item.cover))
        .width(72)
        .height(72)
        .objectFit(ImageFit.Cover)
        .borderRadius(6)
    } else {
      Column() {
        Text(item.name)
          .fontColor('#fff')
          .fontSize(12)
          .maxLines(2)
          .textOverflow({ overflow: TextOverflow.Ellipsis })
      }
      .justifyContent(FlexAlign.Center)
      .width(72)
      .height(72)
      .backgroundColor('#4A90D9')
      .borderRadius(6)
    }

    Column({ space: 4 }) {
      // 名称 + 规格
      Text(item.name)
        .fontSize(14)
        .fontWeight(500)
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

      Row() {
        // 单价（点击整行也进入详情，此处不拦截）
        Text(`￥${item.price}`)
          .fontSize(15)
          .fontColor(Color.Blue)
          .fontWeight(700)
        Blank()
        // 数量加减器：请求在途或达到上下限时按钮禁用
        Row() {
          Text('-')
            .fontSize(16)
            .width(28)
            .height(28)
            .textAlign(TextAlign.Center)
            .backgroundColor(item.quantity <= 1 ? '#F7F8FA' : '#F1F3F5')
            .borderRadius(4)
            .fontColor(item.quantity <= 1 ? '#C0C4CC' : $r('sys.color.ohos_id_color_text_primary'))
            .enabled(!item.pending)
            .onClick(() => {
              this.cart.decrease(item.id)
            })
          Text(`${item.quantity}`)
            .fontSize(15)
            .width(36)
            .textAlign(TextAlign.Center)
          Text('+')
            .fontSize(16)
            .width(28)
            .height(28)
            .textAlign(TextAlign.Center)
            .backgroundColor('#F1F3F5')
            .borderRadius(4)
            .enabled(!item.pending)
            .onClick(() => {
              this.cart.increase(item.id)
            })
        }
        .alignItems(VerticalAlign.Center)

        // 删除按钮
        Text('删除')
          .fontSize(13)
          .fontColor('#E84E4E')
          .margin({ left: 10 })
          .onClick(() => {
            this.cart.remove(item.id)
          })
      }
      .width('100%')
    }
    .alignItems(HorizontalAlign.Start)
    .layoutWeight(1)
    // 整行点击跳转详情页
    .onClick(() => {
      this.goGoodsDetail(item)
    })
  }

  // 失效商品内容区：置灰展示 + 移除按钮
  @Builder
  InvalidItemContent(item: CartItemModel) {
    if (item.cover !== '') {
      Image(resolveUrl(item.cover))
        .width(72)
        .height(72)
        .objectFit(ImageFit.Cover)
        .borderRadius(6)
        .opacity(0.5)
    } else {
      Column() {
        Text(item.name)
          .fontColor('#fff')
          .fontSize(12)
          .maxLines(2)
          .textOverflow({ overflow: TextOverflow.Ellipsis })
      }
      .justifyContent(FlexAlign.Center)
      .width(72)
      .height(72)
      .backgroundColor('#9AA3B0')
      .borderRadius(6)
    }

    Column({ space: 4 }) {
      Text(item.name)
        .fontSize(14)
        .fontWeight(500)
        .fontColor('#C0C4CC')
        .maxLines(1)
        .textOverflow({ overflow: TextOverflow.Ellipsis })
      // 失效提示：商品已下架或删除
      Text('已失效')
        .fontSize(11)
        .fontColor('#C0C4CC')
        .backgroundColor('#F2F3F5')
        .borderRadius(4)
        .padding({ left: 6, right: 6, top: 2, bottom: 2 })
    }
    .alignItems(HorizontalAlign.Start)
    .layoutWeight(1)

    // 移除失效条目
    Text('移除')
      .fontSize(13)
      .fontColor('#E84E4E')
      .onClick(() => {
        this.cart.remove(item.id)
      })
  }

  // 底部结算栏：全选 + 合计金额/件数 + 去结算
  @Builder
  Footer() {
    Row({ space: 10 }) {
      // 全选
      Row({ space: 4 }) {
        Checkbox()
          .select(this.cart.allSelected)
          .selectedColor('#E84E4E')
          .onChange((isChecked: boolean) => {
            this.cart.selectAll(isChecked)
          })
        Text('全选')
          .fontSize(13)
          .fontColor($r('sys.color.ohos_id_color_text_secondary'))
      }
      .onClick(() => {
        // 点击「全选」整块区域与点 Checkbox 行为一致
        this.cart.selectAll(!this.cart.allSelected)
      })

      Blank()

      // 合计（仅统计勾选的有效商品）
      Column() {
        Row() {
          Text('合计：')
            .fontSize(13)
            .fontColor($r('sys.color.ohos_id_color_text_secondary'))
          Text(`￥${this.cart.totalPrice}`)
            .fontSize(17)
            .fontColor(Color.Blue)
            .fontWeight(700)
        }
        Text(`共 ${this.cart.selectedCount} 件`)
          .fontSize(11)
          .fontColor($r('sys.color.ohos_id_color_text_tertiary'))
      }
      .alignItems(HorizontalAlign.End)

      // 去结算：无勾选时禁用；跳转订单确认页（勾选条目从 cart.selectedItems 读取）
      Button('去结算')
        .height(38)
        .fontSize(15)
        .fontColor('#fff')
        .backgroundColor(this.cart.selectedCount > 0 ? '#E84E4E' : '#F0A0A0')
        .enabled(this.cart.selectedCount > 0)
        .onClick(() => {
          this.navStack.pushPathByName('CheckoutPage', null)
        })
    }
    .width('100%')
    .height(56)
    .padding({ left: 12, right: 12 })
    .backgroundColor('#fff')
    .border({ width: { top: 1 }, color: '#EEE' })
  }
}
