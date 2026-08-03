import { GoodsModel } from '../model/GoodsModel'
import { ViewGoodsModel } from '../viewmodel/ViewHomeModel'
import { isRefresh } from '../components/isRefresh'

const Bg_color: ResourceColor[] = ['#4A90D9', '#E84E4E', '#34B7A7']

@ComponentV2
@Entry
export struct GoodsDetailPage {
  @Param navStack: NavPathStack = new NavPathStack()
  @Param goods: ViewGoodsModel = new ViewGoodsModel()
  @Local currentIndex: number = 0

  build() {
    NavDestination() {
      isRefresh({ toastText: '刷新完成' }) {
        Scroll() {
          Column() {
            // ForEach(this.goods.goods.slice(), (i: GoodsModel) => {
            //   this.Detail(i)
            // })
          }
        }
      }
    }
    .width('100%')
    .title(this.goods.goods[this.currentIndex].name)

  }

  @Builder
  Detail(i: GoodsModel, index?: number) {
    Column() {
      Column() {
        Text(i.name)
          .fontColor('#fff')
          .fontWeight(600)
          .fontSize(26)
      }
      .justifyContent(FlexAlign.Center)
      .width('90%')
      .height(150)
      .backgroundColor(Bg_color[(index ?? 0) % Bg_color.length])
      .borderRadius(8)

    }
  }
}