import { ViewMineModel } from '../viewmodel/ViewMineModel'
import { ProfileModel } from '../model/ProfileModel'
import { MineListModel } from '../model/MineModel'

@ComponentV2
export struct MinePage {
  @Param viewmodel: ViewMineModel = new ViewMineModel()
  @Param navStack: NavPathStack = new NavPathStack()

  build() {
      Column({ space: 10 }) {
        // 用户资料区域
        this.profileSection()
        
        // 功能列表区域
        this.listSection()
      }
  }

  @Builder
  profileSection() {
    Row({ space: 10 }) {
      SymbolGlyph(this.viewmodel.profile.avatar)
        .fontSize(60)

      Text(this.viewmodel.profile.name)
        .fontSize(18)
        .fontWeight(600)
        .fontColor('#000')
    }
    .backgroundColor(Color.Gray)
    .width('100%')
    // .padding({ top: 30, bottom: 20 })
    // .alignItems(HorizontalAlign.Center)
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