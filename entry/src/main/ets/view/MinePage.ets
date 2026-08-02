import { ViewMineModel } from '../viewmodel/ViewMineModel'
import { MineListModel } from '../model/MineModel'

@ComponentV2
export struct MinePage {
  @Param viewmodel: ViewMineModel = new ViewMineModel()
  @Param navStack: NavPathStack = new NavPathStack()

  build() {
    Scroll() {
      Column({ space: 10 }) {
        this.profileSection()
        this.listSection()
      }
    }
    .scrollBar(BarState.Off)
    .backgroundColor($r('sys.color.color_sidebarcontainer_sub_bg'))
  }

  @Builder
  profileSection() {
    Column({ space: 10 }) {
      SymbolGlyph(this.viewmodel.profile.avatar)
        .fontSize(60)
        .fontColor([$r('sys.color.ohos_id_color_toolbar_icon_actived')])

      Text(this.viewmodel.profile.user)
        .fontSize(18)
        .fontWeight(600)
        .fontColor($r('sys.color.ohos_id_color_text_primary'))
    }
    .width('100%')
    .padding({ top: 30, bottom: 20 })
    .backgroundColor('#fff')
    .alignItems(HorizontalAlign.Center)
  }

  @Builder
  listSection() {
    Column() {
      ForEach(this.viewmodel.list, (item: MineListModel, index: number) => {
        Row() {
          SymbolGlyph(item.icon)
            .fontSize(24)
            .fontColor([$r('sys.color.ohos_id_color_text_secondary')])
            .margin({ right: 15 })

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
          if (item.id === '4' && item.text === '设置') {
            this.navStack.pushPath({ name: 'SettingPage' })
          }
        })
      })
    }
    .width('100%')
    .borderRadius(8)
  }
}
