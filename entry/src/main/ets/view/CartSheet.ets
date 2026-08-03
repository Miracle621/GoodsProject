import { CartViewModel } from '../viewmodel/CartViewModel'
import { CartItemModel } from '../model/CartItemModel'

/**
 * 购物车视图模块（半屏内容）
 *
 * 作为 bindSheet 半模态弹窗的内容渲染，数据由共享的 CartViewModel 驱动：
 * - 空购物车：居中占位文案
 * - 商品列表：名称 / 单价 / 数量加减器 / 删除
 * - 底部：合计金额 + 清空购物车
 * 所有增删改直接调用 CartViewModel 的业务方法，@Trace 驱动界面实时刷新。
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
        // 商品列表：以商品 id 作为列表项唯一标识
        List({ space: 10 }) {
          ForEach(this.cart.items, (item: CartItemModel) => {
            ListItem() {
              this.CartItemRow(item)
            }
          }, (item: CartItemModel) => item.goods.id.toString())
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

  // 单个购物车条目：名称 + 单价 + 数量加减器 + 删除
  @Builder
  CartItemRow(item: CartItemModel) {
    Row() {
      // 商品名称与单价
      Column() {
        Text(item.goods.name)
          .fontSize(15)
          .fontColor($r('sys.color.ohos_id_color_text_primary'))
          .maxLines(1)
          .textOverflow({ overflow: TextOverflow.Ellipsis })
        Text(`￥${item.goods.price}`)
          .fontSize(13)
          .fontColor(Color.Blue)
          .fontWeight(700)
          .margin({ top: 4 })
      }
      .alignItems(HorizontalAlign.Start)
      .layoutWeight(1)

      // 数量加减器
      Row() {
        Text('-')
          .fontSize(16)
          .width(28)
          .height(28)
          .textAlign(TextAlign.Center)
          .backgroundColor('#F1F3F5')
          .borderRadius(4)
          .onClick(() => {
            this.cart.decrease(item.goods.id)
          })
        Text(`${item.count}`)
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
          .onClick(() => {
            this.cart.increase(item.goods.id)
          })
      }
      .alignItems(VerticalAlign.Center)

      // 删除按钮
      Text('删除')
        .fontSize(13)
        .fontColor('#E84E4E')
        .margin({ left: 12 })
        .onClick(() => {
          this.cart.remove(item.goods.id)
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
        Text(`合计：￥${this.cart.totalPrice}`)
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
                this.cart.clear()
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
