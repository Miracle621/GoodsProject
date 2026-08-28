import { HistoryItemModel } from '../model/HistoryItemModel'
import { HistoryViewModel } from '../viewmodel/HistoryViewModel'
import { HomeViewModel } from '../viewmodel/HomeViewModel'
import { resolveUrl } from '../common/ApiConfig'

const Bg_color: ResourceColor[] = ['#4A90D9', '#E84E4E', '#34B7A7']

/**
 * 历史浏览页
 *
 * 展示本机保存的最近浏览商品，支持点击重新进入商品详情、单条删除。
 */
@ComponentV2
export struct HistoryPage {
  @Param navStack: NavPathStack = new NavPathStack()
  @Param goods: HomeViewModel = new HomeViewModel()
  @Local historyVM: HistoryViewModel = new HistoryViewModel()

  aboutToAppear(): void {
    this.historyVM.load()
  }

  build() {
    NavDestination() {
      if (this.historyVM.items.length === 0) {
        Column({ space: 8 }) {
          SymbolGlyph($r('sys.symbol.clock'))
            .fontSize(48)
            .fontColor([$r('sys.color.ohos_id_color_text_tertiary')])
          Text('暂无浏览记录')
            .fontSize(14)
            .fontColor($r('sys.color.ohos_id_color_text_tertiary'))
        }
        .width('100%')
        .height('100%')
        .justifyContent(FlexAlign.Center)
      } else {
        List({ space: 10 }) {
          ForEach(this.historyVM.items, (item: HistoryItemModel, index: number) => {
            ListItem() {
              this.historyItem(item, index)
            }
            .backgroundColor($r('sys.color.ohos_id_color_card_bg'))
            .borderRadius(14)
          }, (item: HistoryItemModel) => item.id.toString())
        }
        .width('100%')
        .height('100%')
        .padding({ left: 14, right: 14, top: 12 })
        .scrollBar(BarState.Off)
      }
    }
    .title('历史浏览')
    .backgroundColor($r('sys.color.ohos_id_color_sub_background'))
  }

  @Builder
  historyItem(item: HistoryItemModel, index: number) {
    Row({ space: 12 }) {
      // 封面图/占位图
      Stack() {
        if (item.cover !== '') {
          Image(resolveUrl(item.cover))
            .width(64)
            .height(64)
            .borderRadius(12)
            .objectFit(ImageFit.Cover)
        } else {
          Column() {
            Text(item.productName.charAt(0))
              .fontSize(22)
              .fontColor(Color.White)
              .fontWeight(600)
          }
          .justifyContent(FlexAlign.Center)
          .width(64)
          .height(64)
          .borderRadius(12)
          .backgroundColor(Bg_color[index % 3])
        }
      }
      .width(64)
      .height(64)
      .clip(true)

      Column({ space: 4 }) {
        Text(item.productName)
          .fontSize(15)
          .fontColor($r('sys.color.ohos_id_color_text_primary'))
          .maxLines(1)
          .textOverflow({ overflow: TextOverflow.Ellipsis })
        Row({ space: 6 }) {
          SymbolGlyph($r('sys.symbol.clock'))
            .fontSize(13)
            .fontColor([$r('sys.color.ohos_id_color_text_secondary')])
          Text(item.time)
            .fontSize(12)
            .fontColor($r('sys.color.ohos_id_color_text_secondary'))
        }
        Text(`￥${item.price}`)
          .fontSize(15)
          .fontColor(Color.Blue)
          .fontWeight(700)
      }
      .alignItems(HorizontalAlign.Start)
      .layoutWeight(1)

      Column() {
        SymbolGlyph($r('sys.symbol.trash'))
          .fontSize(20)
          .fontColor([$r('sys.color.ohos_id_color_text_secondary')])
      }
      .padding(10)
      .onClick(() => {
        this.getUIContext().showAlertDialog({
          title: '提示',
          message: '确定删除该浏览记录吗？',
          primaryButton: {
            value: '取消',
            action: () => {
            }
          },
          secondaryButton: {
            value: '删除',
            fontColor: $r('sys.color.ohos_id_color_alert'),
            action: () => {
              this.historyVM.remove(item.id)
              this.getUIContext().getPromptAction().showToast({ message: '已删除' })
            }
          }
        })
      })
    }
    .width('100%')
    .padding(12)
    .onClick(() => {
      this.goods.loadGoodsDetail(item.productId).then(() => {
        this.navStack.pushPath({ name: 'GoodsDetailPage' })
      }).catch((err: Error) => {
        this.getUIContext().getPromptAction().showToast({ message: err.message || '商品加载失败' })
      })
    })
  }
}