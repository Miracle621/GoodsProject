import { HomeViewModel } from '../viewmodel/HomeViewModel'
import { CategoryModel } from '../model/CategoryModel'
import { GoodsModel } from '../model/GoodsModel'
import { SwiperModel } from '../model/SwiperModel'
import { RefreshContainer } from '../components/RefreshContainer'

const Bg_color: ResourceColor[] = ['#4A90D9', '#E84E4E', '#34B7A7']

@ComponentV2
export struct HomePage {
  @Param viewmodel: HomeViewModel = new HomeViewModel()
  @Param navStack:NavPathStack = new NavPathStack()

  build() {
    NavDestination(){
      RefreshContainer({ toastText: '刷新完成', bgc: $r('sys.color.color_sidebarcontainer_sub_bg') }) {
        Scroll() {
          Column({ space: 10 }) {
            //  轮播图区域
            Swiper() {
              ForEach(this.viewmodel.banner, (i: SwiperModel, index: number) => {
                this.banner(i)
              })
            }
            .width('100%')
            .margin({ bottom: 5, top: 10 })
            .autoPlay(true)
            .interval(3000)

            Grid() {
              ForEach(this.viewmodel.categories, (i: CategoryModel, index: number) => {
                GridItem() {
                  this.categories(i, index)
                }
              })
            }
            .width('100%')
            .borderRadius(8)
            // .height(100)
            .padding({ top: 10, bottom: 10 })
            .backgroundColor('#fff')
            .margin({ bottom: 5, top: 5 })
            .columnsTemplate('1fr 1fr 1fr 1fr')

            Text('精选商品').width('100%').fontSize(22).fontWeight(500).padding({ left: 15, top: 10, bottom: 10 })

            Grid() {
              ForEach(this.viewmodel.goods, (i: GoodsModel, index: number) => {
                GridItem() {
                  this.goods(i, index)
                }
              })
            }
            .columnsTemplate('1fr 1fr')
          }
        }
        .scrollBar(BarState.Off)
        .width('95%')
      }
    }
  }

  @Builder
  categories(i: CategoryModel, index: number) {

    Column({ space: 5 }) {
      SymbolGlyph(i.symbol)
        .backgroundColor(Bg_color[(index ?? 0) % Bg_color.length])
        .fontColor(['#fff'])
        .padding(10)
        .borderRadius('50%')
      Text(i.name)
        .fontSize(12)
    }
    .width('100%')
    .padding(5)

  }

  @Builder
  goods(i: GoodsModel, index: number) {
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

      Column() {
        Text(i.name).fontSize(14).fontColor($r('sys.color.ohos_id_color_text_primary'))
        Text(`￥${i.price}`).fontSize(12).fontColor(Color.Blue).fontWeight(700)
      }
      .width('90%')
      .padding({ top: 5 })
      .alignItems(HorizontalAlign.Start)
    }
    .width('95%')
    .borderRadius(8)
    .height(200)
    .padding({ top: 10, bottom: 10 })
    .backgroundColor('#fff')
    .margin({ bottom: 5, top: 5 })
    .onClick(() => {
      // 1.通过商品 ID 找到对应数据，写入共享数据源的 currentGoods
      this.viewmodel.findGoodsById(i.id)
      // 2.跳转到唯一的商品详情页模板，页面内部直接读取 currentGoods 渲染
      this.navStack.pushPath({ name: 'GoodsDetailPage' })
    })
  }

  @Builder
  banner(i: SwiperModel) {
    Stack() {
      Image(i.image)
        .borderRadius(8)
      Text(i.alt)
        .fontColor(Color.Blue)
        .fontSize(24)
        .align(Alignment.BottomStart)
        .padding(10)
        .width('100%')
        .height('100%')
    }
    .width('100%')
    .height(200)
  }
}
