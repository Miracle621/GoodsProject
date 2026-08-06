import { resolveUrl } from '../common/ApiConfig'
import { isRefresh } from '../components/isRefresh'
import { ProfileModel } from '../model/ProfileModel'
import { AuthViewModel } from '../viewmodel/AuthViewModel'

interface Info {
  name: string
  status: string | number
}

@ComponentV2
export struct PersonalCenter {
  @Param navStack: NavPathStack = new NavPathStack()
  @Param profile: ProfileModel = new ProfileModel($r('sys.symbol.person_2_fill'), '')
  @Param auth: AuthViewModel = new AuthViewModel()
  @Local showFallback: boolean = false

  build() {
    NavDestination() {
      isRefresh() {
        Scroll() {
          Column({ space: 10 }) {
            this.MessageInfo()
            List() {
              ForEach(this.buildInfo(), (i: Info) => {
                this.statusInfo(i)
              })
            }
            .divider({
              strokeWidth: 0.5,
              color: '#cfcfcf',
              startMargin: 16,
              endMargin: 16
            })
            .backgroundColor('#fff')
            .borderRadius(15)
          }
          .width('90%')
          .height('100%')
        }
        .scrollBar(BarState.Off)
        .width('100%')
      }
    }
    .title('个人中心')
    .backgroundColor($r('sys.color.ohos_id_color_sub_background'))
  }

  @Builder
  MessageInfo() {
    Column({ space: 8 }) {
      // 头像：居中单占一行
      Stack({ alignContent: Alignment.Center }) {
        // 已登录且头像地址非空才渲染网络图；空地址/加载失败直接走默认图标
        if (this.auth.currentUser && this.auth.currentUser.avatarUrl !== '') {
          Image(resolveUrl(this.auth.currentUser.avatarUrl))
            .width(64)
            .height(64)
            .borderRadius(32)
            .objectFit(ImageFit.Cover)
            .onError(() => {
              this.showFallback = true
            })
            .onComplete(() => {
              this.showFallback = false
            })
        }
        if (this.showFallback || !this.auth.currentUser || this.auth.currentUser.avatarUrl === '') {
          SymbolGlyph(this.profile.avatar)
            .fontSize(34)
            .fontColor(['#fff'])
        }
      }
      .width(64)
      .height(64)
      .backgroundColor('#ccc')
      .borderRadius(32)

      // 昵称：单占一行
      Text(this.auth.currentUser?.nickname ?? '未登录')
        .fontSize(18)
        .fontWeight(600)
        .fontColor($r('sys.color.ohos_id_color_text_primary'))

      // 账号：单占一行
      Text(this.auth.currentUser?.username ?? '')
        .fontSize(14)
        .fontColor($r('sys.color.ohos_id_color_text_tertiary'))
    }
    .width('100%')
    .padding({ top: 20, bottom: 20 })
    .borderRadius(14)
    .justifyContent(FlexAlign.Center)
  }

  @Builder
  statusInfo(i: Info) {
    ListItem() {
      Row() {
        Text(i.name)
          .fontSize(14)
          .fontColor($r('sys.color.ohos_id_color_text_primary'))
        Blank()
        Text(`${i.status}`)
          .fontSize(14)
          .fontColor(i.name === '账号状态:' && i.status === '异常' ? '#E84E4E' :
            $r('sys.color.ohos_id_color_text_secondary'))
      }
      .width('100%')
      .height(60)
      .padding({ left: 16, right: 16 })
    }
  }

  buildInfo(): Info[] {
    const u = this.auth.currentUser
    return [
      { name: '用户ID:', status: u && u.id > 0 ? u.id : '--' },
      { name: '注册时间:', status: u ? this.formatTime(u.created_at) : '--' },
      { name: '账号状态:', status: u ? (u.status === 1 ? '正常' : '异常') : '--' }
    ]
  }

  formatTime(t: string): string {
    if (!t) return '--'
    return t.replace('T', ' ').slice(0, 19)
  }
}
