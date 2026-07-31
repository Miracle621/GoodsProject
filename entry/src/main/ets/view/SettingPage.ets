import { ViewMineModel } from '../viewmodel/ViewMineModel'
import { SettingListModel } from '../model/MineModel'

@ComponentV2
export struct SettingPage {
  @Param viewmodel: ViewMineModel = new ViewMineModel()
  @Param navStack: NavPathStack = new NavPathStack()

  build() {
    Scroll() {
      Column({ space: 10 }) {
        // 设置列表区域
        this.settingListSection()
      }
    }
    .scrollBar(BarState.Off)
    .backgroundColor($r('sys.color.color_sidebarcontainer_sub_bg'))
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
            // 跳转到关于页面
            this.navStack.pushPath({ name: 'AboutPage' })
          }
        })
      })
    }
    .width('100%')
    .borderRadius(8)
  }
}