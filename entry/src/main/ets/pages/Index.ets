@Entry
@ComponentV2
struct Index {
  private navStack: NavPathStack = new NavPathStack()

  build() {
    Navigation(this.navStack) {
      Tabs({ barPosition: BarPosition.End }) {

      }
    }

  }

  @Builder
  homeTab() {
    Column() {
      SymbolGlyph($r('sys.symbol.house'))
        .fontSize(22)
        .fontColor([])
    }
  }
}