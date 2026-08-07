import { HomeViewModel } from '../viewmodel/HomeViewModel'
import { CartViewModel } from '../viewmodel/CartViewModel'
import { CartSheet } from './CartSheet'
import { RefreshContainer } from '../components/RefreshContainer'

/**
 * 商品详情页（全局唯一模板页）
 *
 * 本页面不直接接收商品对象，而是复用共享数据源 HomeViewModel：
 * 首页点击精选商品 -> findGoodsById() 将对应商品写入 currentGoods -> pushPath 跳转本页
 * -> 本页读取 currentGoods 渲染。数据完全由 HomeViewModel 中的 Goods 驱动。
 *
 * 页面布局分上下两区：
 * - 上区：下拉刷新 + 商品内容（弹性占满剩余空间）
 * - 下区：底部固定操作栏（购物车图标 + 加入购物车 + 立即购买），
 *         位于 Scroll 之外，不随内容滚动、不受下拉刷新影响。
 *
 * 购物车半屏：点击底部购物车图标或「加入购物车」都会弹出 bindSheet 半模态，
 * 弹窗内容为独立视图模块 CartSheet，复用同一 CartViewModel 实例保证数据互通。
 */
// 头图占位色块色板，与首页精选商品卡片风格保持统一
const Bg_color: ResourceColor[] = ['#4A90D9', '#E84E4E', '#34B7A7']

@ComponentV2
export struct GoodsDetailPage {
  @Param navStack: NavPathStack = new NavPathStack()
  // 共享数据源实例（与首页为同一实例），详情数据通过 currentGoods 驱动
  @Param goods: HomeViewModel = new HomeViewModel()
  // 共享购物车数据源实例（与购物车半屏内容为同一实例）
  @Param cart: CartViewModel = new CartViewModel()
  // bindSheet 半模态开关
  // 注意：使用普通单向绑定而非 !! 双向绑定。双向绑定在本版本下并非所有
  // 关闭路径（拖拽/点X/点蒙层）都会复位状态，会导致关闭后二次点击打不开；
  // 因此依赖 onWillDisappear 回调在任意关闭路径下显式复位。
  @Local showCartSheet: boolean = false

  build() {
    NavDestination() {
      Column() {
        // 上区：下拉刷新 + 内容区，外层 Column 的 layoutWeight 占满底部栏之外的
        // 剩余空间，下拉刷新仅作用于内容区，底部固定栏位置不受影响
        Column() {
          RefreshContainer({ toastText: '刷新完成' }) {
            Scroll() {
              // currentGoods 为 null 时不渲染，避免未选中商品时出现空指针
              if (this.goods.currentGoods !== null) {
                Column({ space: 10 }) {
                  this.Header()
                  this.InfoCard()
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

  // 商品名称 + 价格卡片（购买入口已移入底部固定操作栏）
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

  // 底部固定操作栏：购物车图标(带角标) + 加入购物车 + 立即购买
  // bindSheet 挂在购物车图标节点上（具体内层节点，不能挂在 NavDestination 本身）
  @Builder
  BottomBar() {
    Row() {
      // 左：购物车图标，右上角叠加实时件数角标
      Stack({ alignContent: Alignment.Center }) {
        SymbolGlyph($r('sys.symbol.cart'))
          .fontSize(28)
          .fontColor(['#333'])
        if (this.cart.totalCount > 0) {
          // 角标：实时显示购物车总件数（@Trace 驱动，加购/增减即时刷新）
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
        // 点击购物车图标：直接半屏展示购物车内容
        this.showCartSheet = true
      })
      .bindSheet(
        // 普通单向绑定 + onWillDisappear 显式复位，
        // 覆盖拖拽下滑/关闭按钮/点蒙层等全部关闭路径，保证二次点击可正常打开
        this.showCartSheet,
        this.CartSheetBuilder,
        {
          height: SheetSize.MEDIUM,        // 半屏：约窗口高度的 60%
          dragBar: true,                   // 顶部拖拽条
          showClose: true,                 // 右上角关闭按钮
          title: { title: '购物车' },
          mode: SheetMode.EMBEDDED,        // 挂在当前 NavDestination 下，可被后续压入页面覆盖
          backgroundColor: Color.White,
          onWillDisappear: () => {
            this.showCartSheet = false
          }
        }
      )

      // 右：「加入购物车」——加购后自动半屏弹出购物车
      Button('加入购物车')
        .layoutWeight(1)
        .height(40)
        .margin({ left: 12 })
        .fontSize(15)
        .fontWeight(500)
        .backgroundColor('#E84E4E')
        .onClick(() => {
          // 1.将当前商品写入共享购物车（重复加购自动累加数量）
          this.cart.addGoods(this.goods.currentGoods!)
          // 2.触发半模态，购物车以半屏形式展示
          this.showCartSheet = true
        })

      // 右：「立即购买」——占位，后续开发
      Button('立即购买')
        .layoutWeight(1)
        .height(40)
        .margin({ left: 10 })
        .fontSize(15)
        .fontWeight(500)
        .backgroundColor('#4A90D9')
        .onClick(() => {
          this.getUIContext().getPromptAction().showToast({ message: '立即购买功能开发中' })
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
