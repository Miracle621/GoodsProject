import { CartViewModel } from '../viewmodel/CartViewModel'
import { CartItemModel } from '../model/CartItemModel'
import { resolveUrl } from '../common/ApiConfig'

/**
 * 购物车视图模块（半屏内容）
 *
 * 作为商品详情页 bindSheet 半模态弹窗的内容渲染，数据由共享的 CartViewModel 驱动：
 * - 空购物车：居中占位文案
 * - 商品列表：封面 / 名称 / 规格 / 单价 / 数量加减器 / 删除（失效商品置灰）
 * - 底部：合计金额 + 清空购物车
 * 所有增删改直接调用 CartViewModel 的业务方法，与服务端同步，@Trace 驱动界面刷新。
 */
@ComponentV2
export struct CartSheet {
  // 共享购物车数据源（与宿主页面同一实例）
  @Param cart: CartViewModel = new CartViewModel()

  build() {
    Column() {
      if (this.cart.items.length === 0) {
        // 空购物车占位
        Column() {
          Text('购物车还是空的，快去挑选心仪的商品吧')
            .fontSize(14)
            .fontColor($r('sys.color.ohos_id_color_text_tertiary'))
        }
        .justifyContent(FlexAlign.Center)
        .layoutWeight(1)
        .width('100%')
      } else {
        // 商品列表：以购物车条目 id 作为列表项唯一标识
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

        // 底部合计栏
        this.Footer()
      }
    }
    .width('100%')
    .height('100%')
    .padding({ left: 16, right: 16, top: 8, bottom: 16 })
  }

  // 单个购物车条目：封面 + 名称/规格/单价 + 数量加减器 + 删除
  @Builder
  CartItemRow(item: CartItemModel) {
    Row({ space: 10 }) {
      // 封面图（失效商品置灰）
      if (item.cover !== '') {
        Image(resolveUrl(item.cover))
          .width(48)
          .height(48)
          .objectFit(ImageFit.Cover)
          .borderRadius(6)
          .opacity(item.available ? 1 : 0.5)
      } else {
        Column() {
          Text(item.name)
            .fontColor('#fff')
            .fontSize(10)
            .maxLines(2)
            .textOverflow({ overflow: TextOverflow.Ellipsis })
        }
        .justifyContent(FlexAlign.Center)
        .width(48)
        .height(48)
        .backgroundColor(item.available ? '#4A90D9' : '#9AA3B0')
        .borderRadius(6)
      }

      // 名称 / 规格 / 单价
      Column({ space: 2 }) {
        Text(item.name)
          .fontSize(14)
          .fontWeight(500)
          .fontColor(item.available ? $r('sys.color.ohos_id_color_text_primary') : '#C0C4CC')
          .maxLines(1)
          .textOverflow({ overflow: TextOverflow.Ellipsis })
        if (item.specText !== '') {
          Text(item.specText)
            .fontSize(11)
            .fontColor($r('sys.color.ohos_id_color_text_tertiary'))
            .maxLines(1)
            .textOverflow({ overflow: TextOverflow.Ellipsis })
        }
        Text(item.available ? `￥${item.price}` : '已失效')
          .fontSize(14)
          .fontColor(item.available ? Color.Blue : '#C0C4CC')
          .fontWeight(700)
      }
      .alignItems(HorizontalAlign.Start)
      .layoutWeight(1)

      // 数量加减器（失效商品不展示）
      if (item.available) {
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
      }

      // 删除按钮
      Text(item.available ? '删除' : '移除')
        .fontSize(13)
        .fontColor('#E84E4E')
        .margin({ left: 6 })
        .onClick(() => {
          this.cart.remove(item.id)
        })
    }
    .width('100%')
    .padding(12)
    .backgroundColor('#F7F8FA')
    .borderRadius(10)
  }

  // 底部合计栏：总件数 / 合计金额 / 清空
  @Builder
  Footer() {
    Row() {
      Column() {
        // 半屏无勾选交互，合计展示全部有效商品总价（allPrice）
        Text(`合计：￥${this.cart.allPrice}`)
          .fontSize(18)
          .fontColor(Color.Blue)
          .fontWeight(700)
        Text(`共 ${this.cart.totalCount} 件`)
          .fontSize(12)
          .fontColor($r('sys.color.ohos_id_color_text_tertiary'))
          .margin({ top: 2 })
      }
      .alignItems(HorizontalAlign.Start)
      .layoutWeight(1)

      // 清空购物车：遍历删除全部条目后重拉列表
      Text('清空')
        .fontSize(14)
        .fontColor('#E84E4E')
        .onClick(() => {
          // 清空前二次确认
          this.getUIContext().showAlertDialog({
            message: '确定要清空购物车吗？',
            title: '清空购物车',
            primaryButton: {
              value: '取消',
              action: () => {
              }
            },
            secondaryButton: {
              value: '清空',
              fontColor: Color.Red,
              action: () => {
                // 遍历删除服务端条目后重拉列表
                this.cart.clearCart()
              }
            }
          })
        })
    }
    .width('100%')
    .padding({ top: 12 })
    .border({ width: { top: 1 }, color: '#EEE' })
  }
}
