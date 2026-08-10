import { MineViewModel } from '../viewmodel/MineViewModel';
import { MineListModel } from '../model/MineModel';
import { RefreshContainer } from '../components/RefreshContainer';
import { AuthViewModel } from '../viewmodel/AuthViewModel';
import { resolveUrl } from '../common/ApiConfig';
@ComponentV2
export struct ProfilePage {
  @Local showFallback: boolean = false;
  @Param authViewModel: AuthViewModel = new AuthViewModel()
  @Param home: MineViewModel = new MineViewModel()
  @Param navStack: NavPathStack = new NavPathStack()

  build() {
    RefreshContainer() {
      Scroll() {
        Column({ space: 10 }) {
          this.ProfilePage()
          List() {
            ForEach(this.home.list.slice(0, 4), (i: MineListModel) => {
              this.ListItemRow(i)
            })
          }
          .divider({
            strokeWidth: 0.5,
            color: '#cfcfcf',
            startMargin: 48,
            endMargin: 5
          })
          .backgroundColor('#fff')
          .borderRadius(15)

          if (this.home.list.length > 4) {
            List() {
              ForEach(this.home.list.slice(4, 5), (i: MineListModel) => {
                this.ListItemRow(i)
              })
            }
            .backgroundColor('#fff')
            .borderRadius(15)
          }
        }
        .width('90%')
        .height('100%')
      }
    }
  }

  @Builder
  ProfilePage() {
    Flex(
      {
        direction: FlexDirection.Row,
        alignItems: ItemAlign.Center,
        space: { main: { value: 14, unit: 1 } }
      }
    ) {
      Row() {
        // 已登录且头像地址非空才渲染网络图；空地址直接走默认图标，避免发无效请求
        if (this.authViewModel.isLogin && this.authViewModel.currentUser &&
          this.authViewModel.currentUser.avatarUrl !== '') {
          Image(resolveUrl(this.authViewModel.currentUser.avatarUrl))
            .width(48)
            .height(48)
            .borderRadius(24)
            .objectFit(ImageFit.Cover)
            .onError(() => {
              this.showFallback = true //  网络加载失败回退图标
            })
            .onComplete(() => {
              this.showFallback = false // 加载成功 → 清除回退（换账号后新头像成功即恢复）
            })
          if (this.showFallback) {
            SymbolGlyph(this.home.profile.avatar)
              .fontSize(28)
              .fontColor(['#fff'])
          }
        } else {
          SymbolGlyph(this.home.profile.avatar)
            .fontSize(28)
            .fontColor(['#fff'])
        }
      }
      .alignItems(VerticalAlign.Center)
      .justifyContent(FlexAlign.Center)
      .backgroundColor('#ccc')
      .borderRadius('45%')
      .width(48)
      .height(48)

     Column(){
       Text(this.authViewModel.isLogin && this.authViewModel.currentUser ? this.authViewModel.currentUser.nickname :
         this.home.profile.user)
         .fontSize(18)
         // .flexGrow(1) //  分配父组件的剩余空间
       if (this.authViewModel.isLogin && this.authViewModel.currentUser) {
         Text(`账号：${this.authViewModel.currentUser.username}`)   // 账号用户名
           .fontSize(12)
           .fontColor($r('sys.color.ohos_id_color_text_tertiary'))
           .position({x: 0,y:22})
       }
     }
     .alignItems(HorizontalAlign.Start)
    }
    .height(80)
    .borderRadius(14)
    .backgroundColor('#fff')
    .padding({ left: 10 })
    .onClick(() => {
      if (!this.authViewModel.isLogin) {
        this.navStack.pushPath({ name: 'LoginPage' })
      } else {
        this.navStack.pushPath({ name: 'PersonalCenter' })
      }
    })

  }

  @Builder
  ListItemRow(i: MineListModel) {
    ListItem() {
      Row({ space: 10 }) {
        SymbolGlyph(i.icon)
          .fontSize(28)
        Text(i.text)
          .fontSize(14)
        Blank()
        SymbolGlyph($r('sys.symbol.chevron_right')).margin({ right: 20 })
      }
      .padding({ left: 10 })
      .width('100%')
      .height(60)
      .onClick(() => {
        if (i.routerPath) {
          this.navStack.pushPath({ name: i.routerPath })
        }
      })

    }
  }
}