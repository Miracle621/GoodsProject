import { HomeViewModel } from '../viewmodel/HomeViewModel'
import { CategoryModel } from '../model/CategoryModel'
import { GoodsModel } from '../model/GoodsModel'
import { SwiperModel } from '../model/SwiperModel'
import { RefreshContainer } from '../components/RefreshContainer'
import { resolveUrl } from '../common/ApiConfig'

const Bg_color: ResourceColor[] = ['#4A90D9', '#E84E4E', '#34B7A7']

@ComponentV2
export struct HomePage {
  @Param viewmodel: HomeViewModel = new HomeViewModel()
  @Param navStack: NavPathStack = new NavPathStack()

  build() {
    NavDestination() {
      RefreshContainer({
        toastText: '刷新完成',
        bgc: $r('sys.color.color_sidebarcontainer_sub_bg'),
        onRefresh: () => {
          // 下拉刷新：重新生成 seed，整体打乱推荐商品
          this.viewmodel.loadFirstPage()
        }
      }) {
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
        // 上滑加载更多：沿用同一 seed，page 递增
        .onReachEnd(() => {
          this.viewmodel.loadMore()
        })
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
        // 封面图：服务端相对路径，统一拼接服务器地址
        Image(i.cover !== '' ? resolveUrl(i.cover) : '')
          .width('100%')
          .height(150)
          .borderRadius({ topLeft: 8, topRight: 8 })
          .objectFit(ImageFit.Cover)
          .backgroundColor('#F2F3F5')
      }
      .width('100%')

      Column() {
        Text(i.name).fontSize(14).fontColor($r('sys.color.ohos_id_color_text_primary'))
          .maxLines(1)
          .textOverflow({ overflow: TextOverflow.Ellipsis })
        Row() {
          Text(`￥${i.price}`).fontSize(15).fontColor(Color.Blue).fontWeight(700)
          Blank()
          Text(`已售${i.sales}`).fontSize(11).fontColor($r('sys.color.ohos_id_color_text_tertiary'))
        }
        .width('100%')
        .margin({ top: 4 })
      }
      .width('100%')
      .padding({ top: 5 })
      .alignItems(HorizontalAlign.Start)
    }
    .width('100%')
    .borderRadius(8)
    .padding(5)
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
      Image(i.imageUrl !== '' ? resolveUrl(i.imageUrl) : '')
        .borderRadius(8)
        .objectFit(ImageFit.Cover)
      Text(i.title)
        .fontColor(Color.White)
        .fontSize(24)
        .fontWeight(600)
        .align(Alignment.BottomStart)
        .padding(10)
        .width('100%')
        .height('100%')
    }
    .width('100%')
    .height(200)
  }
}
