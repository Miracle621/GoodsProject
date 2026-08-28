import { CategoryModel } from '../model/CategoryModel'
import { GoodsModel } from '../model/GoodsModel'
import { HomeViewModel } from '../viewmodel/HomeViewModel'
import { CategoryViewModel } from '../viewmodel/CategoryViewModel'
import { resolveUrl } from '../common/ApiConfig'

const Bg_color: ResourceColor[] = ['#4A90D9', '#E84E4E', '#34B7A7']

/**
 * 分类 Tab
 *
 * 左侧分类栏 + 右侧商品网格：
 * - 分类数据来自 GET /shop/categories
 * - 商品数据来自 GET /shop/products?category_id=
 * - 点击商品通过共享 HomeViewModel 拉取详情后跳转 GoodsDetailPage
 */
@ComponentV2
export struct CategoryPage {
  @Param navStack: NavPathStack = new NavPathStack()
  // 共享首页/商品详情数据源，用于拉取详情并跳转商品详情页
  @Param goods: HomeViewModel = new HomeViewModel()
  @Local categoryVM: CategoryViewModel = new CategoryViewModel()
  @Local isRefreshing: boolean = false

  aboutToAppear(): void {
    this.categoryVM.loadCategories()
  }

  build() {
    NavDestination() {
      Row() {
        // 左侧分类栏
        Column() {
          List() {
            ForEach(this.categoryVM.categories, (item: CategoryModel, index: number) => {
              ListItem() {
                Column({ space: 4 }) {
                  SymbolGlyph(item.symbol)
                    .fontSize(20)
                    .fontColor([this.categoryVM.selectedIndex === index ? '#E84E4E' :
                      $r('sys.color.ohos_id_color_text_secondary')])
                  Text(item.name)
                    .fontSize(11)
                    .fontColor(this.categoryVM.selectedIndex === index ? '#E84E4E' :
                      $r('sys.color.ohos_id_color_text_secondary'))
                    .maxLines(1)
                    .textOverflow({ overflow: TextOverflow.Ellipsis })
                }
                .width('100%')
                .height(64)
                .justifyContent(FlexAlign.Center)
                .backgroundColor(this.categoryVM.selectedIndex === index ? '#F5F5F5' : Color.Transparent)
                .onClick(() => {
                  this.categoryVM.select(index)
                })
              }
            }, (item: CategoryModel) => item.id.toString())
          }
          .width('100%')
          .height('100%')
          .scrollBar(BarState.Off)
          .backgroundColor($r('sys.color.ohos_id_color_background'))
        }
        .width(92)
        .height('100%')

        // 右侧商品区
        Refresh({ refreshing: this.isRefreshing }) {
          Scroll() {
            if (this.categoryVM.categories.length === 0) {
              Column({ space: 8 }) {
                SymbolGlyph($r('sys.symbol.square_grid_2x2'))
                  .fontSize(48)
                  .fontColor([$r('sys.color.ohos_id_color_text_tertiary')])
                Text(this.categoryVM.message.length > 0 ? this.categoryVM.message : '暂无分类')
                  .fontSize(14)
                  .fontColor($r('sys.color.ohos_id_color_text_tertiary'))
              }
              .width('100%')
              .height('100%')
              .justifyContent(FlexAlign.Center)
            } else if (this.categoryVM.products.length === 0) {
              Column({ space: 8 }) {
                SymbolGlyph($r('sys.symbol.square_grid_2x2'))
                  .fontSize(48)
                  .fontColor([$r('sys.color.ohos_id_color_text_tertiary')])
                Text('暂无商品')
                  .fontSize(14)
                  .fontColor($r('sys.color.ohos_id_color_text_tertiary'))
              }
              .width('100%')
              .height('100%')
              .justifyContent(FlexAlign.Center)
            } else {
              Grid() {
                ForEach(this.categoryVM.products, (product: GoodsModel, index: number) => {
                  GridItem() {
                    this.productCard(product, index)
                  }
                }, (product: GoodsModel) => product.id.toString())
              }
              .columnsTemplate('1fr 1fr')
              .rowsGap(12)
              .columnsGap(12)
              .width('100%')
              .padding({ left: 14, right: 14, top: 12, bottom: 12 })
            }
          }
          .width('100%')
          .height('100%')
          .scrollBar(BarState.Off)
          .align(Alignment.Top)
          .backgroundColor($r('sys.color.ohos_id_color_sub_background'))
        }
        .layoutWeight(1)
        .height('100%')
        .onRefreshing(() => {
          this.isRefreshing = true
          this.categoryVM.reloadSelected(() => {
            this.isRefreshing = false
          })
        })
      }
      .width('100%')
      .height('100%')
    }
  }

  @Builder
  productCard(product: GoodsModel, index: number) {
    Column() {
      if (product.cover !== '') {
        Image(resolveUrl(product.cover))
          .width('100%')
          .aspectRatio(1)
          .borderRadius(8)
          .objectFit(ImageFit.Cover)
      } else {
        Column() {
          Text(product.name.charAt(0))
            .fontSize(28)
            .fontColor(Color.White)
            .fontWeight(600)
        }
        .justifyContent(FlexAlign.Center)
        .width('100%')
        .aspectRatio(1)
        .borderRadius(8)
        .backgroundColor(Bg_color[index % 3])
      }

      Column() {
        Text(product.name)
          .fontSize(13)
          .fontColor($r('sys.color.ohos_id_color_text_primary'))
          .maxLines(1)
          .textOverflow({ overflow: TextOverflow.Ellipsis })
        Row() {
          Text(`￥${product.price}`)
            .fontSize(15)
            .fontColor(Color.Blue)
            .fontWeight(700)
          Blank()
          Text(`已售${product.sales}`)
            .fontSize(11)
            .fontColor($r('sys.color.ohos_id_color_text_tertiary'))
        }
        .width('100%')
        .margin({ top: 4 })
      }
      .alignItems(HorizontalAlign.Start)
      .width('100%')
      .padding({ top: 6, left: 2, right: 2 })
    }
    .padding(8)
    .backgroundColor($r('sys.color.ohos_id_color_card_bg'))
    .borderRadius(12)
    .onClick(() => {
      // 分类页商品可能不在首页已加载列表中，统一走详情接口拉取并写入共享 currentGoods
      this.goods.loadGoodsDetail(product.id).then(() => {
        this.navStack.pushPath({ name: 'GoodsDetailPage' })
      }).catch((err: Error) => {
        this.getUIContext().getPromptAction().showToast({ message: err.message || '商品加载失败' })
      })
    })
  }
}