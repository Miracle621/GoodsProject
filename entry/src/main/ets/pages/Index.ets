import { AboutPage } from '../view/AboutPage';
import { HomePage } from '../view/HomePage';
import { CategoryPage } from '../view/CategoryPage';
import { HistoryPage } from '../view/HistoryPage';
import { LoginPage } from '../view/LoginPage';
import { ProfilePage } from '../view/ProfilePage';
import { GoodsDetailPage } from '../view/GoodsDetailPage';
import { HomeViewModel } from '../viewmodel/HomeViewModel';
import { CartViewModel } from '../viewmodel/CartViewModel';
import { CartPage } from '../view/CartPage';
import { SymbolGlyphModifier } from '@ohos.arkui.modifier';
import { SettingPage } from '../view/SettingPage';
import { AuthViewModel } from '../viewmodel/AuthViewModel';
import { MineViewModel } from '../viewmodel/MineViewModel';
import { PersonalCenter } from '../view/PersonalCenter';
import { FeedViewModel } from '../viewmodel/FeedViewModel';
import { DiscoverPage } from '../view/DiscoverPage';
import { registerSessionExpiredHandler } from '../common/HttpClient';
import { PublishPage } from '../view/PublishPage';
import { PostDetailPage } from '../view/PostDetailPage';
import { getAccessToken } from '../common/ApiConfig';
import { AddressViewModel } from '../viewmodel/AddressViewModel';
import { OrderViewModel } from '../viewmodel/OrderViewModel';
import { AddressListPage } from '../view/AddressListPage';
import { AddressEditPage } from '../view/AddressEditPage';
import { CheckoutPage } from '../view/CheckoutPage';
import { OrderListPage } from '../view/OrderListPage';
import { OrderDetailPage } from '../view/OrderDetailPage';

interface TabItem {
  id: number
  name: string
  icon: Resource
  bgc?: ResourceColor
}

const tabItem: TabItem[] = [
  { id: 0, name: '首页', icon: $r('sys.symbol.house') },
  { id: 1, name: '分类', icon: $r('sys.symbol.circle_grid_2x2') },
  { id: 2, name: '发现', icon: $r('sys.symbol.compass') },
  { id: 3, name: '购物车', icon: $r('sys.symbol.cart') },
  {
    id: 4,
    name: '我的',
    icon: $r('sys.symbol.person'),
    bgc: $r('sys.color.color_sidebarcontainer_sub_bg')
  }
]


@Entry
@ComponentV2
struct Index {
  @Local CurrentTabIndex: number = 0
  @Local lastTabIndex: number = 0 // 记录上一次停留的 Tab，未登录点「发现」时回退用
  // 全局唯一持有的首页/商品数据源，首页与商品详情页共享同一实例，保证数据互通
  @Local MainGoodsModel: HomeViewModel = new HomeViewModel()
  // 全局唯一持有的购物车数据源，详情页半屏购物车与后续购物车 Tab 共享同一实例
  @Local MainCartModel: CartViewModel = new CartViewModel()
  // 全局唯一持有的收货地址数据源，地址列表/编辑页与结算页共享同一实例
  @Local MainAddressModel: AddressViewModel = new AddressViewModel()
  // 全局唯一持有的订单数据源，订单列表/详情页与结算页共享同一实例
  @Local MainOrderModel: OrderViewModel = new OrderViewModel()
  @Local MainAuthModel: AuthViewModel = new AuthViewModel()
  @Local MainMineModel: MineViewModel = new MineViewModel()
  @Local MainFeedModel: FeedViewModel = new FeedViewModel()
  private navStack: NavPathStack = new NavPathStack()

  aboutToAppear(): void {
    registerSessionExpiredHandler(() => {
      this.MainAuthModel.isLogin = false
      this.MainAuthModel.currentUser = undefined
      // 会话过期：清空购物车内存列表（服务端购物车数据不动，重新登录后拉取）
      this.MainCartModel.clear()
      // 会话过期：同步清空地址与订单内存数据（服务端不动，重新登录后拉取）
      this.MainAddressModel.clear()
      this.MainOrderModel.clear()
      // 会话过期：同步清空首页与发现页内存数据（服务端不动，重新登录后拉取）
      this.MainGoodsModel.clear()
      this.MainFeedModel.clear()
      this.getUIContext().getPromptAction().showToast({ message: '登录已过期，请重新登录' })
      this.pushLoginPage()
    })
    // 开屏登录态校验：无本地令牌时优先跳转登录页
    // 首页接口需登录，未登录直接引导登录，避免进首页后因 401 再被弹回
    // 延迟到 Navigation 挂载后再 push，避免路由栈尚未就绪导致跳转丢失
    if (getAccessToken() === '') {
      setTimeout(() => {
        this.pushLoginPage()
      }, 0)
    }
  }

  // 跳转登录页（防重入）：登录页已在路由栈中时不再重复 push
  // 开屏校验、会话过期处理器、Tab 守卫可能并发/先后触发，统一收敛到一处避免叠加登录页
  private pushLoginPage(): void {
    const pathNames = this.navStack.getAllPathName()
    if (pathNames.indexOf('LoginPage') >= 0) {
      return
    }
    this.navStack.pushPathByName('LoginPage', null)
  }

  build() {
    Navigation(this.navStack) {
      Tabs({ barPosition: BarPosition.End, index: $$this.CurrentTabIndex }) {
        ForEach(tabItem, (item: TabItem) => {
          TabContent() {
            if (item.id === 0) {
              // 首页：共享 MainGoodsModel 数据源，并传入全局路由栈用于跳转详情页
              HomePage({ viewmodel: this.MainGoodsModel, navStack: this.navStack })
            } else if (item.id === 1) {
              CategoryPage({ navStack: this.navStack, goods: this.MainGoodsModel })
            } else if (item.id === 2) {
              DiscoverPage({ feed: this.MainFeedModel, navStack: this.navStack, auth: this.MainAuthModel })
            } else if (item.id === 3) {
              // 购物车 Tab：共享 MainCartModel 与 MainGoodsModel，空态「去逛逛」切回首页
              CartPage({
                cart: this.MainCartModel,
                goods: this.MainGoodsModel,
                navStack: this.navStack,
                onGoHome: () => {
                  this.CurrentTabIndex = 0
                }
              })
            } else if (item.id === 4) {
              ProfilePage({ home: this.MainMineModel, authViewModel: this.MainAuthModel, navStack: this.navStack })
            }
          }
          .tabBar(this.TabItem(item)) //
        })
      }
      .divider({ strokeWidth: 1 })
      // 未登录点击「首页」/「发现」/「购物车」Tab：回退到原 Tab 并直接跳转登录页（均需登录）
      .onChange((index: number) => {
        if ((index === 0 || index === 2 || index === 3) && !this.MainAuthModel.isLogin) {
          this.CurrentTabIndex = this.lastTabIndex
          this.pushLoginPage()
          return
        }
        this.lastTabIndex = index
      })
    }
    .backgroundColor($r('sys.color.color_sidebarcontainer_sub_bg'))
    //  通过当前选中的索引 this.CurrentTabIndex 来访问对应项的 name 属性
    .title(tabItem[this.CurrentTabIndex].name)
    .titleMode(NavigationTitleMode.Full)
    .navDestination(this.PageMap)
  }

  //  路由表分发器
  @Builder
  PageMap(name: string) {
    if (name === 'SettingPage') {
      SettingPage({
        navStack: this.navStack,
        Auth: this.MainAuthModel,
        cart: this.MainCartModel,
        feed: this.MainFeedModel,
        goods: this.MainGoodsModel,
        order: this.MainOrderModel
      })
    } else if (name === 'AboutPage') {
      AboutPage()
} else if (name === 'HistoryPage') {
        HistoryPage({ navStack: this.navStack, goods: this.MainGoodsModel })
    } else if (name === 'LoginPage') {
      LoginPage({
        authViewModel: this.MainAuthModel,
        navStack: this.navStack,
        // 登录成功回调：开屏未登录时首页跳过了自动加载，登录后在这里触发加载
        onLoginSuccess: () => {
          this.MainGoodsModel.loadFirstPage()
          this.MainCartModel.loadCart()
          this.MainAddressModel.loadAddresses()
          this.MainOrderModel.loadFirstPage()
        },
        // 未登录点返回：跳转到「我的」Tab（首次开屏放弃登录，或任意未登录场景返回）
        onLoginCancel: () => {
          this.CurrentTabIndex = 4
        }
      })
    } else if (name === 'GoodsDetailPage') {
      // 商品详情页：仅一个模板页面，数据由 HomeViewModel 中的 currentGoods 驱动；
      // 同时注入共享购物车数据源，供半屏购物车使用
      GoodsDetailPage({ goods: this.MainGoodsModel, cart: this.MainCartModel, navStack: this.navStack })
    } else if (name === 'PersonalCenter') {
      PersonalCenter({ navStack: this.navStack, auth: this.MainAuthModel, profile: this.MainMineModel.profile })
    } else if (name === 'PublishPage') {
      PublishPage({ navStack: this.navStack, feed: this.MainFeedModel })
    } else if (name === 'PostDetailPage') {
      PostDetailPage({ feed: this.MainFeedModel, auth: this.MainAuthModel, navStack: this.navStack })
    } else if (name === 'AddressListPage') {
      AddressListPage({ address: this.MainAddressModel, navStack: this.navStack })
    } else if (name === 'AddressEditPage') {
      AddressEditPage({ address: this.MainAddressModel, navStack: this.navStack })
    } else if (name === 'CheckoutPage') {
      CheckoutPage({
        cart: this.MainCartModel,
        address: this.MainAddressModel,
        order: this.MainOrderModel,
        navStack: this.navStack
      })
    } else if (name === 'OrderListPage') {
      OrderListPage({ order: this.MainOrderModel, navStack: this.navStack })
    } else if (name === 'OrderDetailPage') {
      OrderDetailPage({ order: this.MainOrderModel, navStack: this.navStack })
    }
  }

  @Builder
  TabItem(item: TabItem) {
    // 固定尺寸容器居中承载图标：角标以绝对定位叠加在图标右上角，不参与布局，图标位置恒定不位移
    Stack({ alignContent: Alignment.Center }) {
      this.TabIcon(item)
      // 购物车 Tab：件数大于 0 时在图标右上角显示角标（实时显示全部商品件数）
      if (item.id === 3 && this.MainCartModel.totalCount > 0) {
        Text(this.MainCartModel.totalCount > 99 ? '99+' : `${this.MainCartModel.totalCount}`)
          .fontSize(10)
          .fontColor(Color.White)
          .backgroundColor('#E84E4E')
          .borderRadius(9)
          .constraintSize({ minHeight: 18, minWidth: 18 })
          .textAlign(TextAlign.Center)
          .padding({ left: 4, right: 4, top: 3, bottom: 3 })
          .position({ x: 42, y: 2 })
      }
    }
    .width(64)
    .height(52)
  }

  // Tab 图标 + 名称（角标内外共用同一份内容）
  @Builder
  TabIcon(item: TabItem) {
    Column() {
      SymbolGlyph()
        .attributeModifier(
          new SymbolGlyphModifier(item.icon)
        )
        .fontSize(24)
        .fontColor([this.CurrentTabIndex === item.id ? $r('sys.color.ohos_id_color_toolbar_icon_actived') :
          $r('sys.color.ohos_id_color_text_tertiary')])
      Text(item.name)
        .fontSize(14)
        .fontColor(this.CurrentTabIndex === item.id ? $r('sys.color.ohos_id_color_toolbar_icon_actived') :
          $r('sys.color.ohos_id_color_text_tertiary'))
    }
  }
}