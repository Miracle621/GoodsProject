import { ViewMineModel } from '../viewmodel/ViewMineModel'
import { ProfileModel } from '../model/ProfileModel'
import { MineListModel, SettingListModel, AboutModel } from '../model/MineModel'

@ComponentV2
export struct MinePage {
  @Param viewmodel: ViewMineModel = new ViewMineModel()
  @Param navStack: NavPathStack = new NavPathStack()

  build() {
    Scroll() {
      Column({ space: 10 }) {
        // 用户资料区域
        this.profileSection()
        
        // 功能列表区域
        this.listSection()
        
        // 设置列表区域
        this.settingSection()
        
        // 关于信息区域
        this.aboutSection()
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
      
      Text(this.viewmodel.profile.name)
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

  @Builder
  settingSection() {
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
      })
    }
    .width('100%')
    .borderRadius(8)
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