import { ViewGoodsModel } from '../viewmodel/ViewHomeModel'
import { isRefresh } from '../components/isRefresh'

/**
 * 商品详情页（全局唯一模板页）
 *
 * 本页面不直接接收商品对象，而是复用共享数据源 ViewGoodsModel：
 * 首页点击精选商品 -> findGoodsById() 将对应商品写入 currentGoods -> pushPath 跳转本页
 * -> 本页读取 currentGoods 渲染。数据完全由 ViewHomeModel 中的 Goods 驱动。
 */
// 头图占位色块色板，与首页精选商品卡片风格保持统一
const Bg_color: ResourceColor[] = ['#4A90D9', '#E84E4E', '#34B7A7']

@ComponentV2
export struct GoodsDetailPage {
  @Param navStack: NavPathStack = new NavPathStack()
  // 共享数据源实例（与首页为同一实例），详情数据通过 currentGoods 驱动
  @Param goods: ViewGoodsModel = new ViewGoodsModel()

  build() {
    NavDestination() {
      isRefresh({ toastText: '刷新完成' }) {
        Scroll() {
          // currentGoods 为 null 时不渲染，避免未选中商品时出现空指针
          if (this.goods.currentGoods !== null) {
            Column({ space: 10 }) {
              this.Header()
              this.InfoCard()
              this.DescCard()
            }
            .width('95%')
            .margin({ top: 10 })
          }
        }
        .scrollBar(BarState.Off)
      }
    }
    .width('100%')
    // 标题动态跟随当前商品名称
    .title(this.goods.currentGoods?.name ?? '商品详情')
  }

  // 头图占位块：彩色背景 + 商品名，颜色随商品 id 轮换
  // 仅在上层 if (currentGoods !== null) 分支中调用，非空断言安全
  @Builder
  Header() {
    Column() {
      Text(this.goods.currentGoods!.name)
        .fontColor('#fff')
        .fontWeight(600)
        .fontSize(28)
    }
    .justifyContent(FlexAlign.Center)
    .width('100%')
    .height(200)
    .backgroundColor(Bg_color[this.goods.currentGoods!.id % Bg_color.length])
    .borderRadius(8)
  }

  // 商品名称 + 价格卡片
  @Builder
  InfoCard() {
    Column() {
      Text(this.goods.currentGoods!.name)
        .fontSize(18)
        .fontWeight(600)
        .fontColor($r('sys.color.ohos_id_color_text_primary'))
      Text(`￥${this.goods.currentGoods!.price}`)
        .fontSize(24)
        .fontColor(Color.Blue)
        .fontWeight(700)
        .margin({ top: 8 })
    }
    .width('100%')
    .padding(15)
    .alignItems(HorizontalAlign.Start)
    .backgroundColor('#fff')
    .borderRadius(8)
  }

  // 商品简介卡片
  @Builder
  DescCard() {
    Column() {
      Text('商品简介')
        .fontSize(16)
        .fontWeight(600)
        .fontColor($r('sys.color.ohos_id_color_text_primary'))
      Text(this.goods.currentGoods!.desc)
        .fontSize(14)
        .fontColor($r('sys.color.ohos_id_color_text_secondary'))
        .lineHeight(22)
        .margin({ top: 8 })
    }
    .width('100%')
    .padding(15)
    .alignItems(HorizontalAlign.Start)
    .backgroundColor('#fff')
    .borderRadius(8)
  }
}
