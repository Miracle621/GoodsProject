import { HomePage } from '../view/HomePage'
import { MinePage } from '../view/MinePage'
import { SettingPage } from '../view/SettingPage'
import { AboutPage } from '../view/AboutPage'
import { ViewGoodsModel } from '../viewmodel/ViewHomeModel'
import { SymbolGlyphModifier } from '@kit.ArkUI'
import { ViewMineModel } from '../viewmodel/ViewMineModel'

interface TabItem {
  id: number
  name: string
  icon: Resource
}

const tabItem: TabItem[] = [
  { id: 0, name: '首页', icon: $r('sys.symbol.house') },
  { id: 1, name: '分类', icon: $r('sys.symbol.circle_grid_2x2') },
  { id: 2, name: '购物车', icon: $r('sys.symbol.cart') },
  { id: 3, name: '我的', icon: $r('sys.symbol.person') }
]


@Entry
@ComponentV2
struct Index {
  private navStack: NavPathStack = new NavPathStack()
  @Local CurrentTabIndex: number = 3
  @Local MainGoodsModel: ViewGoodsModel = new ViewGoodsModel()
  @Local viewMineModel: ViewMineModel = new ViewMineModel()

  build() {
    Navigation(this.navStack) {
      Tabs({ barPosition: BarPosition.End, index: $$this.CurrentTabIndex }) {
        ForEach(tabItem, (item: TabItem) => {
          TabContent() {
            if (item.id === 0) {
              HomePage({ viewmodel: this.MainGoodsModel })
            } else if (item.id === 1) {
              Text(item.name + " 尚未开发")
            } else if (item.id === 2) {
              Text(item.name + " 尚未开发")
            } else if (item.id === 3) {
              MinePage({ viewmodel: this.viewMineModel, navStack: this.navStack })
            }
          }
          .tabBar(
            new BottomTabBarStyle({ normal: new SymbolGlyphModifier(item.icon) }, item.name))
        })
      }
      .divider({ strokeWidth: 1 })
    }
    //  通过当前选中的索引 this.CurrentTabIndex 来访问对应项的 name 属性
    .title(tabItem[this.CurrentTabIndex].name)
    .titleMode(NavigationTitleMode.Mini)
    .navDestination((name: string) => {
      if (name === 'SettingPage') {
        return this.SettingDestination()
      } else if (name === 'AboutPage') {
        return this.AboutDestination()
      }
      return null
    })
    .hideBackButton(true)
  }

  @Builder
  TabItem(item: TabItem) {
    Column() {
      SymbolGlyph(item.icon)
        .fontColor([this.CurrentTabIndex === item.id ? $r('sys.color.ohos_id_color_toolbar_icon_actived') :
          $r('sys.color.ohos_id_color_text_tertiary')])
      Text(item.name)
        .fontColor(this.CurrentTabIndex === item.id ? $r('sys.color.ohos_id_color_toolbar_icon_actived') :
          $r('sys.color.ohos_id_color_text_tertiary'))
    }
  }

  @Builder
  SettingDestination() {
    NavDestination() {
      SettingPage({ viewmodel: this.viewMineModel, navStack: this.navStack })
    }
  }

  @Builder
  AboutDestination() {
    NavDestination() {
      AboutPage({ viewmodel: this.viewMineModel, navStack: this.navStack })
    }
  }
}