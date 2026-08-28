import { SettingListModel } from '../model/MineModel';
import { MineViewModel } from '../viewmodel/MineViewModel';
import { AuthViewModel } from '../viewmodel/AuthViewModel';
import { CartViewModel } from '../viewmodel/CartViewModel';
import { FeedViewModel } from '../viewmodel/FeedViewModel';
import { HomeViewModel } from '../viewmodel/HomeViewModel';
import { OrderViewModel } from '../viewmodel/OrderViewModel';

@ComponentV2
export struct SettingPage {
  @Param SettingList: MineViewModel = new MineViewModel()
  @Param Auth: AuthViewModel = new AuthViewModel()
  @Param cart: CartViewModel = new CartViewModel()
  // 登出时同步清空共享内存数据（服务端不动），避免换账号后残留上一账号缓存
  @Param feed: FeedViewModel = new FeedViewModel()
  @Param goods: HomeViewModel = new HomeViewModel()
  @Param order: OrderViewModel = new OrderViewModel()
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

        if (this.Auth.isLogin) {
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
          this.Auth.logout()
          // 清空各模块内存列表：数据存于服务端且按用户隔离，
          // 退出后清掉避免残留上一账号的数据，下次登录会重新拉取
          this.cart.clear()
          this.feed.clear()
          this.goods.clear()
          this.order.clear()
          this.getUIContext().getPromptAction().showToast({ message: '已退出登录' })
        }
      }
    })
  }
}
