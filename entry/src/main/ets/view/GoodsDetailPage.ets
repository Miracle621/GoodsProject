import { HomeViewModel } from '../viewmodel/HomeViewModel'
import { CartViewModel } from '../viewmodel/CartViewModel'
import { GoodsModel } from '../model/GoodsModel'
import { GoodsTag } from '../model/GoodsModel'
import { GoodsSpec } from '../model/GoodsModel'
import { CartSheet } from './CartSheet'
import { RefreshContainer } from '../components/RefreshContainer'
import { resolveUrl } from '../common/ApiConfig'

/**
 * 商品详情页（全局唯一模板页）
 *
 * 本页面不直接接收商品对象，而是复用共享数据源 HomeViewModel：
 * 首页点击精选商品 -> findGoodsById() 将对应商品写入 currentGoods -> pushPath 跳转本页
 * -> 本页读取 currentGoods 渲染。数据完全由 HomeViewModel 中的 Goods 驱动。
 *
 * 页面布局分上下两区：
 * - 上区：下拉刷新 + 商品内容（头图图集 / 标签 / 价格销量 / 规格选择 / 富文本详情）
 * - 下区：底部固定操作栏（购物车图标 + 加入购物车 + 立即购买）
 *
 * 购物车半屏：点击底部购物车图标或「加入购物车」都会弹出 bindSheet 半模态，
 * 弹窗内容为独立视图模块 CartSheet，复用同一 CartViewModel 实例保证数据互通。
 */
@ComponentV2
export struct GoodsDetailPage {
  @Param navStack: NavPathStack = new NavPathStack()
  // 共享数据源实例（与首页为同一实例），详情数据通过 currentGoods 驱动
  @Param goods: HomeViewModel = new HomeViewModel()
  // 共享购物车数据源实例（与购物车半屏内容为同一实例）
  @Param cart: CartViewModel = new CartViewModel()
  // bindSheet 半模态开关
  @Local showCartSheet: boolean = false
  // 规格选择器状态：每个规格组当前选中的下标，-1 表示未选（下标对应 specs 顺序）
  @Local specSelection: number[] = []

  aboutToAppear(): void {
    // 进入页面时按当前商品的规格组数量初始化选择状态
    const count = this.goods.currentGoods ? this.goods.currentGoods.specs.length : 0
    this.specSelection = new Array(count).fill(-1)
  }

  // 详情页图集：优先商品详情图 images，兜底封面 cover，都空则返回空数组
  getDetailImages(): string[] {
    const current = this.goods.currentGoods
    if (!current) {
      return []
    }
    if (current.images.length > 0) {
      return current.images
    }
    if (current.cover !== '') {
      return [current.cover]
    }
    return []
  }

  /**
   * 拼接规格选择文本（对齐购物车接口 spec_text 格式，如 "颜色:黑色;容量:256G"）
   * 仅拼接已选中（specSelection[i] != -1）的规格组；未选任何规格时返回空串（接口允许）
   */
  buildSpecText(): string {
    const current = this.goods.currentGoods
    if (!current || current.specs.length === 0) {
      return ''
    }
    const parts: string[] = []
    for (let i = 0; i < current.specs.length; i++) {
      const index = this.specSelection[i]
      if (index !== undefined && index >= 0 && index < current.specs[i].values.length) {
        parts.push(`${current.specs[i].name}:${current.specs[i].values[index]}`)
      }
    }
    return parts.join(';')
  }

  build() {
    NavDestination() {
      Column() {
        Column() {
          RefreshContainer({ toastText: '刷新完成' }) {
            Scroll() {
              if (this.goods.currentGoods !== null) {
                Column({ space: 10 }) {
                  this.Gallery()
                  this.InfoCard()
                  this.SpecCard()
                  this.DescCard()
                }
                .width('95%')
                .margin({ top: 10, bottom: 10 })
              }
            }
            .scrollBar(BarState.Off)
          }
        }
        .layoutWeight(1)

        // 下区：底部固定操作栏，仅在有商品数据时展示
        if (this.goods.currentGoods !== null) {
          this.BottomBar()
        }
      }
      .width('100%')
      .height('100%')
    }
    .width('100%')
    // 标题动态跟随当前商品名称
    .title(this.goods.currentGoods?.name ?? '商品详情')
  }

  // 头图图集：Swiper 轮播，无图时显示占位色块
  @Builder
  Gallery() {
    if (this.getDetailImages().length > 0) {
      Swiper() {
        ForEach(this.getDetailImages(), (url: string) => {
          Image(resolveUrl(url))
            .width('100%')
            .height(200)
            .objectFit(ImageFit.Cover)
            .borderRadius(8)
        })
      }
      .width('100%')
      .height(200)
      .autoPlay(true)
      .interval(4000)
      .indicator(true)
      .borderRadius(8)
    } else {
      Column() {
        Text(this.goods.currentGoods!.name)
          .fontColor('#fff')
          .fontWeight(600)
          .fontSize(28)
      }
      .justifyContent(FlexAlign.Center)
      .width('100%')
      .height(200)
      .backgroundColor('#4A90D9')
      .borderRadius(8)
    }
  }

  // 商品名称 + 标签 + 价格/销量/浏览量/库存卡片
  @Builder
  InfoCard() {
    Column() {
      Text(this.goods.currentGoods!.name)
        .fontSize(18)
        .fontWeight(600)
        .fontColor($r('sys.color.ohos_id_color_text_primary'))
        .width('100%')

      // 彩色标签行（tags：{name, color}）
      if (this.goods.currentGoods!.tags.length > 0) {
        Row({ space: 6 }) {
          ForEach(this.goods.currentGoods!.tags, (tag: GoodsTag) => {
            Text(tag.name)
              .fontSize(11)
              .fontColor(tag.color !== '' ? tag.color : '#409eff')
              .borderRadius(4)
              .border({ width: 1, color: tag.color !== '' ? tag.color : '#409eff' })
              .padding({ left: 6, right: 6, top: 2, bottom: 2 })
          })
        }
        .width('100%')
        .margin({ top: 8 })
      }

      Row() {
        Text(`￥${this.goods.currentGoods!.price}`)
          .fontSize(26)
          .fontColor(Color.Blue)
          .fontWeight(700)
        Blank()
        Column() {
          Text(`已售 ${this.goods.currentGoods!.sales}`)
            .fontSize(12)
            .fontColor($r('sys.color.ohos_id_color_text_tertiary'))
          Text(`浏览 ${this.goods.currentGoods!.viewCount}`)
            .fontSize(12)
            .fontColor($r('sys.color.ohos_id_color_text_tertiary'))
          Text(`库存 ${this.goods.currentGoods!.stock}`)
            .fontSize(12)
            .fontColor($r('sys.color.ohos_id_color_text_tertiary'))
        }
        .alignItems(HorizontalAlign.End)
      }
      .width('100%')
      .margin({ top: 10 })
    }
    .width('100%')
    .padding(15)
    .alignItems(HorizontalAlign.Start)
    .backgroundColor('#fff')
    .borderRadius(8)
  }

  // 规格选择卡片：每个规格组一行，值可点选（选中高亮）
  @Builder
  SpecCard() {
    if (this.goods.currentGoods!.specs.length > 0) {
      Column() {
        Text('选择规格')
          .fontSize(16)
          .fontWeight(600)
          .fontColor($r('sys.color.ohos_id_color_text_primary'))

        ForEach(this.goods.currentGoods!.specs, (spec: GoodsSpec, specIndex: number) => {
          Column() {
            Text(spec.name)
              .fontSize(13)
              .fontColor($r('sys.color.ohos_id_color_text_secondary'))

            Flex({ wrap: FlexWrap.Wrap }) {
              ForEach(spec.values, (value: string, valueIndex: number) => {
                Text(value)
                  .fontSize(13)
                  .padding({ left: 14, right: 14, top: 6, bottom: 6 })
                  .margin({ right: 8, top: 6 })
                  .borderRadius(16)
                  .backgroundColor(this.specSelection[specIndex] === valueIndex ? '#E8F3FF' : '#F2F3F5')
                  .fontColor(this.specSelection[specIndex] === valueIndex ? '#4A90D9' : $r('sys.color.ohos_id_color_text_primary'))
                  .border({
                    width: 1,
                    color: this.specSelection[specIndex] === valueIndex ? '#4A90D9' : 'transparent'
                  })
                  .onClick(() => {
                    // 更新选中状态：先拷贝再整体赋值，触发 @Local 刷新
                    const next = this.specSelection.slice()
                    next[specIndex] = valueIndex
                    this.specSelection = next
                  })
              })
            }
            .width('100%')
            .margin({ top: 4 })
          }
          .width('100%')
          .alignItems(HorizontalAlign.Start)
          .margin({ top: 10 })
        })
      }
      .width('100%')
      .padding(15)
      .alignItems(HorizontalAlign.Start)
      .backgroundColor('#fff')
      .borderRadius(8)
    }
  }

  // 商品详情（富文本 HTML，由商家后台 wangEditor 编辑）
  @Builder
  DescCard() {
    Column() {
      Text('商品详情')
        .fontSize(16)
        .fontWeight(600)
        .fontColor($r('sys.color.ohos_id_color_text_primary'))

      if (this.goods.currentGoods!.description !== '') {
        RichText(this.goods.currentGoods!.description)
          .width('100%')
          .margin({ top: 8 })
      } else {
        Text('暂无商品介绍')
          .fontSize(14)
          .fontColor($r('sys.color.ohos_id_color_text_secondary'))
          .margin({ top: 8 })
      }
    }
    .width('100%')
    .padding(15)
    .alignItems(HorizontalAlign.Start)
    .backgroundColor('#fff')
    .borderRadius(8)
  }

  // 底部固定操作栏：购物车图标(带角标) + 加入购物车 + 立即购买
  @Builder
  BottomBar() {
    Row() {
      // 左：购物车图标，右上角叠加实时件数角标
      Stack({ alignContent: Alignment.Center }) {
        SymbolGlyph($r('sys.symbol.cart'))
          .fontSize(28)
          .fontColor(['#333'])
        if (this.cart.totalCount > 0) {
          Text(`${this.cart.totalCount}`)
            .fontSize(10)
            .fontColor('#fff')
            .backgroundColor('#E84E4E')
            .borderRadius(8)
            .padding({ left: 4, right: 4, top: 1, bottom: 1 })
            .margin({left:20,bottom:20})
        }
      }
      .width(52)
      .height(52)
      .onClick(() => {
        this.showCartSheet = true
      })
      .bindSheet(
        this.showCartSheet,
        this.CartSheetBuilder,
        {
          height: SheetSize.MEDIUM,
          dragBar: true,
          showClose: true,
          title: { title: '购物车' },
          mode: SheetMode.EMBEDDED,
          backgroundColor: Color.White,
          onWillDisappear: () => {
            this.showCartSheet = false
          }
        }
      )

      Button('加入购物车')
        .layoutWeight(1)
        .height(40)
        .margin({ left: 12 })
        .fontSize(15)
        .fontWeight(500)
        .backgroundColor('#E84E4E')
        .onClick(() => {
          // 走服务端加购：同商品同规格自动合并；成功后打开半屏购物车展示最新列表
          this.cart.addGoods(this.goods.currentGoods!.id, this.buildSpecText(), 1).then(() => {
            this.showCartSheet = true
          }).catch((err: Error) => {
            // 失败原因（如 4001 商品已下架）由 ViewModel 写入 errorMsg，这里 toast 提示
            this.getUIContext().getPromptAction().showToast({ message: err.message })
          })
        })

      Button('立即购买')
        .layoutWeight(1)
        .height(40)
        .margin({ left: 10 })
        .fontSize(15)
        .fontWeight(500)
        .backgroundColor('#4A90D9')
        .onClick(() => {
          // 立即购买：复用购物车通道（API 7.11 下单只支持 cart_item_ids）——
          // 加购当前商品并仅勾选该条目，再跳结算页确认下单
          this.cart.buyNow(this.goods.currentGoods!.id, this.buildSpecText(), 1).then(() => {
            this.navStack.pushPathByName('CheckoutPage', null)
          }).catch((err: Error) => {
            this.getUIContext().getPromptAction().showToast({ message: err.message })
          })
        })
    }
    .width('100%')
    .height(56)
    .padding({ left: 12, right: 12 })
    .backgroundColor('#fff')
    .border({ width: { top: 1 }, color: '#EEE' })
  }

  // 购物车半屏内容：渲染独立视图模块 CartSheet，共享同一 CartViewModel 实例
  @Builder
  CartSheetBuilder() {
    CartSheet({ cart: this.cart })
  }
}
