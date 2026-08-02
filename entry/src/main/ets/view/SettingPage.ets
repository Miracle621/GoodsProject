import { SettingListModel } from '../model/MineModel';
import { ViewMineModel } from '../viewmodel/ViewMineModel';

@ComponentV2
export struct Settingpage {
  @Param SettingList: ViewMineModel = new ViewMineModel()
  @Param navStack: NavPathStack = new NavPathStack()

  build() {
    NavDestination() {
      Column({ space: 10 }) {
        List() {
          ForEach(this.SettingList.setting_list.slice(0, 3), (i: SettingListModel) => {
            this.List(i)
          })
        }
        .divider({
          strokeWidth: 0.5,
          color: '#cfcfcf',
          startMargin: 5,
          endMargin: 5
        })
        .backgroundColor('#fff')
        .borderRadius(15)

        List() {
          ForEach(this.SettingList.setting_list.slice(3, 4), (i: SettingListModel) => {
            this.List(i)
          })
        }
        .backgroundColor('#fff')
        .borderRadius(15)
      }
      .width('90%')
      .margin({ top: 10 })
    }
    .title('设置')
    .backgroundColor($r('sys.color.ohos_id_color_sub_background'))
  }

  @Builder
  List(i: SettingListModel) {
    ListItem() {
      Row() {
        Text(i.text)
          .fontSize(14)
        Blank()
        SymbolGlyph($r('sys.symbol.chevron_right'))
      }
      .width('100%')
      .padding({ left: 15, right: 15 })
      .onClick(() => {
       console.log( `[Settingpage] 点击了: ${i.text}, 它的路由路径是: ${i.routerPath}`)
        if (i.routerPath) {
          this.navStack.pushPath({ name: i.routerPath })
        }
      })
    }
    .height(50)
    .width('100%')
  }
}