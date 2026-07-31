import { ViewMineModel } from '../viewmodel/ViewMineModel'
import { AboutModel } from '../model/MineModel'

@ComponentV2
export struct AboutPage {
  @Param viewmodel: ViewMineModel = new ViewMineModel()
  private navStack: NavPathStack = new NavPathStack()

  build() {
    Navigation(this.navStack) {
      Scroll() {
        Column({ space: 10 }) {
          // 关于信息区域
          this.aboutSection()
        }
      }
      .scrollBar(BarState.Off)
      .backgroundColor($r('sys.color.color_sidebarcontainer_sub_bg'))
    }
    .title('关于')
    .titleMode(NavigationTitleMode.Mini)
    .hideBackButton(false)
  }

  @Builder
  aboutSection() {
    Column({ space: 5 }) {
      ForEach(this.viewmodel.about, (item: AboutModel, index: number) => {
        Row() {
          SymbolGlyph(item.icon)
            .fontSize(24)
            .fontColor([$r('sys.color.ohos_id_color_toolbar_icon_actived')])
            .margin({ right: 15 })
          
          Column({ space: 2 }) {
            Text(item.text)
              .fontSize(16)
              .fontColor($r('sys.color.ohos_id_color_text_primary'))
            
            Text(`版本 ${item.version_N}`)
              .fontSize(12)
              .fontColor($r('sys.color.ohos_id_color_text_secondary'))
          }
          .alignItems(HorizontalAlign.Start)
          .layoutWeight(1)
        }
        .width('100%')
        .padding({ left: 15, right: 15, top: 10, bottom: 10 })
        .backgroundColor('#fff')
      })
    }
    .width('100%')
    .borderRadius(8)
  }
}