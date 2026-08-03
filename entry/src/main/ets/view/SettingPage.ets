import { SettingListModel } from '../model/MineModel';
import { ViewMineModel } from '../viewmodel/ViewMineModel';
import { AuthViewModel } from '../viewmodel/AuthViewModel';

@ComponentV2
export struct SettingPage {
  @Param SettingList: ViewMineModel = new ViewMineModel()
  @Param Auth: AuthViewModel = new AuthViewModel()
  @Param navStack: NavPathStack = new NavPathStack()
  @Local showLogout: boolean = false
  @Local isLogin: boolean = true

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

        if (this.isLogin) {
          this.LogoutButton()
        }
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
        if (i.routerPath) {
          this.navStack.pushPath({ name: i.routerPath })
        }
      })
    }
    .height(50)
    .width('100%')
  }

  @Builder
  LogoutButton() {
    Row() {
      Text('退出登录')
        .fontSize(14)
        .fontColor('#E84E4E')
    }
    .width('100%')
    .height(50)
    .justifyContent(FlexAlign.Center)
    .backgroundColor('#fff')
    .borderRadius(15)
    .onClick(() => {
      this.LogoutDiaLog()
    })
  }

  LogoutDiaLog(): void {
    this.getUIContext().showAlertDialog({
      message: '确定要退出当前账号吗',
      title: '退出登录',
      primaryButton: {
        value: '取消', action: () => {
        }
      },
      secondaryButton: {
        value: '退出登录', fontColor: Color.Red, action: () => {
          this.navStack.pop()
          this.isLogin = false
          this.getUIContext().getPromptAction().showToast({ message: '已退出登录' })
        }
      }


    })
  }
}
