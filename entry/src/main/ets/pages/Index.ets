// const TabIndexHome = 0
// const TabIndexCategory = 0
// const TabIndexCart = 0
// const TabIndexProfile = 0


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
  @Local CurrentTabIndex: number = 0

  build() {
    Navigation(this.navStack) {
      Tabs({ barPosition: BarPosition.End, index: $$this.CurrentTabIndex }) {
        ForEach(tabItem, (item: TabItem) => {
          TabContent() {
            Text(item.name)
          }
          .tabBar(this.ButtomTab(item))
        })
      }
    }
  }

  @Builder
  ButtomTab(item:TabItem) {
    Column() {
      SymbolGlyph(item.icon)
        .fontSize(22)
        .fontColor([this.CurrentTabIndex === item.id ? $r('sys.color.ohos_id_color_toolbar_icon_actived') :
          $r('sys.color.gray_01')])
      Text(item.name)
        .fontSize(22)
        .fontColor(this.CurrentTabIndex === item.id ? $r('sys.color.ohos_id_color_toolbar_icon_actived') :
          $r('sys.color.gray_01'))
    }
  }
}