import { AboutPage } from '../view/AboutPage';
import { HomePage } from '../view/HomePage';
import { LoginPage } from '../view/LoginPage';
import { ProfilePage } from '../view/ProfilePage';
import { ViewGoodsModel } from '../viewmodel/ViewHomeModel';
import { SymbolGlyphModifier } from '@ohos.arkui.modifier';
import { SettingPage } from '../view/SettingPage';

interface TabItem {
  id: number
  name: string
  icon: Resource
  bgc?: ResourceColor
}

const tabItem: TabItem[] = [
  { id: 0, name: '首页', icon: $r('sys.symbol.house') },
  { id: 1, name: '分类', icon: $r('sys.symbol.circle_grid_2x2') },
  { id: 2, name: '购物车', icon: $r('sys.symbol.cart') },
  {
    id: 3,
    name: '我的',
    icon: $r('sys.symbol.person'),
    bgc: $r('sys.color.color_sidebarcontainer_sub_bg')
  }
]


@Entry
@ComponentV2
struct Index {
  @Local CurrentTabIndex: number = 0
  @Local MainGoodsModel: ViewGoodsModel = new ViewGoodsModel()
  private  Vm: ViewGoodsModel = new ViewGoodsModel()
  private navStack: NavPathStack = new NavPathStack()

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
              ProfilePage({ navStack: this.navStack })
            }
          }
          .tabBar(this.TabItem(item)) //
        })
      }
      .divider({ strokeWidth: 1 })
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
      SettingPage({ navStack: this.navStack })
    } else if (name === 'AboutPage') {
      AboutPage()
    } else if (name === 'LoginPage') {
      LoginPage({ navStack: this.navStack })
    }
  }

  @Builder
  TabItem(item: TabItem) {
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