import { ViewGoodsModel } from '../viewmodel/ViewHomeModel'
import { isRefresh } from '../components/isRefresh'

const Bg_color: ResourceColor[] = ['#4A90D9', '#E84E4E', '#34B7A7']

@ComponentV2
@Entry
export struct GoodsDetailPage {
  @Param navStack: NavPathStack = new NavPathStack()
  @Param goods: ViewGoodsModel = new ViewGoodsModel()

  build() {
    NavDestination() {
      isRefresh({ toastText: '刷新完成' }) {
        Scroll() {
          Column() {

          }
        }
      }
    }
    .width('100%')
    .title()

  }

}