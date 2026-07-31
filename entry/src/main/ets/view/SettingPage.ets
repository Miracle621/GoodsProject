import { ViewMineModel } from '../viewmodel/ViewMineModel'
import { SettingListModel } from '../model/MineModel'

@ComponentV2
export struct SettingPage {
  @Param viewmodel: ViewMineModel = new ViewMineModel()
  private navStack: NavPathStack = new NavPathStack()

  build() {
    NavDestination() {
      Scroll() {
        Column({ space: 10 }) {
          this.settingListSection()
        }
      }
      .scrollBar(BarState.Off)
      .backgroundColor($r('sys.color.color_sidebarcontainer_sub_bg'))
    }
    .title('设置')
    .onReady((ctx: NavDestinationContext) => {
      this.navStack = ctx.pathStack
    })
  }

  @Builder
  settingListSection() {
    Column() {
      ForEach(this.viewmodel.setting_list, (item: SettingListModel, index: number) => {
        Row() {
          Text(item.text)
            .fontSize(16)
            .fontColor($r('sys.color.ohos_id_color_text_primary'))
            .layoutWeight(1)

          SymbolGlyph($r('sys.symbol.chevron_right'))
            .fontSize(16)
            .fontColor([$r('sys.color.ohos_id_color_text_tertiary')])
        }
        .width('100%')
        .height(50)
        .padding({ left: 15, right: 15 })
        .backgroundColor('#fff')
        .onClick(() => {
          if (item.id === '4') {
            this.navStack.pushPath({ name: 'AboutPage' })
          }
        })
      })
    }
    .width('100%')
    .borderRadius(8)
  }
}
