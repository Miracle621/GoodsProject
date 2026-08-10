import { resolveUrl } from '../common/ApiConfig'
import { RefreshContainer } from '../components/RefreshContainer'
import { ProfileModel } from '../model/ProfileModel'
import { AuthViewModel } from '../viewmodel/AuthViewModel'
import { PersonalCenterViewModel } from '../viewmodel/PersonalCenterViewModel'
import { BusinessError } from '@kit.BasicServicesKit'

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
  @Local pc: PersonalCenterViewModel = new PersonalCenterViewModel()
  @Local newNickname: string = ''
  @Local private isShow: boolean = false

  @Builder
  nicknameSheetBuilder() {
    Column() {
      Text('修改昵称')
        .fontSize(20)
        .fontWeight(FontWeight.Medium)
        .margin({ top: 20, bottom: 10 })

      TextInput({
        placeholder: '请输入新昵称',
        text: this.newNickname
      })
        .onChange((value: string) => {
          this.newNickname = value
        })
        .width('90%')
        .margin({ top: 5, bottom: 20 })
        .backgroundColor('#F5F5F5')
        .borderRadius(8)

      Row() {
        Button('取消')
          .width('40%')
          .backgroundColor('#E0E0E0')
          .fontColor(Color.Black)
          .onClick(() => {
            this.isShow = false; // 关闭半模态
            this.newNickname = ''; // 清空输入
          })

        Button('确认')
          .width('40%')
          .backgroundColor('#007AFF')
          .fontColor(Color.White)
          .onClick(() => {
            // 调用修改昵称的方法
            const nickname = this.newNickname
            if (nickname.trim().length === 0) {
              return
            }
            this.pc.updateNickname(this.auth, nickname).then((ok: boolean) => {
              this.getUIContext().getPromptAction().showToast({
                message: ok ? '昵称已更新' : (this.auth.errorMsg || '修改失败，请稍后重试')
              })
            })
            this.isShow = false; // 关闭半模态
            this.newNickname = ''; // 清空输入
          })
          .enabled(!this.auth.isLoading) // 请求中禁用，防连点
      }
      .justifyContent(FlexAlign.SpaceAround)
      .width('100%')
      .padding({ bottom: 20 })
    }
    .width('100%')
    .height('100%')
    .backgroundColor(Color.White)
    .borderRadius({ topLeft: 16, topRight: 16 })
  }

  build() {
    NavDestination() {
      RefreshContainer() {
        Scroll() {
          Column({ space: 7 }) {
            this.MessageInfo()
            this.changeNickname()
            this.changeAvatar()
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
  changeNickname() {
    Row({space:3}) {
      Text('修改昵称').fontSize(13).fontColor($r('sys.color.ohos_id_color_toolbar_icon_actived'))
      SymbolGlyph($r('sys.symbol.chevron_right')).fontSize(13).fontColor([$r('sys.color.ohos_id_color_toolbar_icon_actived')])
    }
    .bindSheet($$this.isShow, this.nicknameSheetBuilder(), {
      height: 280, // 半模态的高度
      backgroundColor: Color.White,
      showClose: true, // 显示右上角关闭按钮
      dragBar: true, // 显示顶部的拖拽条
      onWillDisappear: () => {
        // 半模态即将消失时的回调，可在此清空输入
        this.newNickname = '';
      }
    })
    .onClick(() => {
      if (this.auth.currentUser) {
        console.log(this.auth.currentUser.nickname)
        this.isShow = true
      }
    })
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
    .padding({ top: 20, bottom: 10 })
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

  @Builder
  changeAvatar() {
    Column() {
      Button('更换头像')
        .fontSize(12)
        .width(81)
        .height(35)
        .buttonStyle(ButtonStyleMode.TEXTUAL)
        .fontColor($r('sys.color.ohos_id_color_text_secondary'))
        .backgroundColor($r('sys.color.background_fourth'))
        .enabled(!this.pc.uploading)
        .onClick(() => {
          this.handleUploadAvatar()
        })
    }
    .width('100%')
    .justifyContent(FlexAlign.Center)
  }

  buildInfo(): Info[] {
    const u = this.auth.currentUser
    return [
      { name: '用户ID:', status: u && u.id > 0 ? u.id : '--' },
      { name: '注册时间:', status: u ? this.formatTime(u.created_at) : '--' },
      { name: '账号状态:', status: u ? (u.status === 1 ? '正常' : '异常') : '--' }
    ]
  }

  // 头像上传入口：委托给 PersonalCenterViewModel，仅负责结果提示
  private async handleUploadAvatar(): Promise<void> {
    try {
      const ok = await this.pc.pickAndUploadAvatar(this.auth)
      this.getUIContext().getPromptAction().showToast({
        message: ok ? '头像已更新' : (this.auth.errorMsg || '上传失败，请稍后重试')
      })
    } catch (err) {
      const e = err as BusinessError
      console.log(`[PersonalCenter] pick/upload avatar failed: ${e.code}, ${e.message}`)
      this.getUIContext().getPromptAction().showToast({
        message: this.auth.errorMsg || '头像更新失败，请稍后重试'
      })
    }
  }

  private formatTime(t: string): string {
    if (!t) {
      return '--'
    }
    return t.replace('T', ' ').slice(0, 19)
  }
}
