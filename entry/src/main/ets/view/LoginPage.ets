import { RefreshContainer } from '../components/RefreshContainer';
import { AuthViewModel } from '../viewmodel/AuthViewModel';

@ComponentV2
export struct LoginPage {
  @Param authViewModel: AuthViewModel = new AuthViewModel()
  @Param navStack: NavPathStack = new NavPathStack()
  @Param onLoginSuccess: () => void = () => {} // 登录/注册成功后回调（Index 注入，用于刷新首页数据）
  @Param onLoginCancel: () => void = () => {} // 未登录点返回时回调（Index 注入，用于切换到「我的」页）
  @Local isRegister: boolean = false
  @Local isPasswordShow: boolean = false
  @Local username: string = ''
  @Local password: string = ''
  @Local confirmPassword: string = ''
  @Local isAgree: boolean = false

  build() {
    NavDestination() {
      RefreshContainer() {
        Column() {
          this.TopMessage()
          this.TabBar()
          Column({ space: 12 }) {
            this.InputCard($r('sys.symbol.person'), '请输入账号', this.username, false, (v: string) => {
              this.username = v
            })
            this.PasswordCard()
            if (this.isRegister) {
              this.InputCard($r('sys.symbol.lock_fill'), '请再次输入密码', this.confirmPassword, true, (v: string) => {
                this.confirmPassword = v
              })
            }
            this.SubmitButton()
            if (!this.isRegister) {
              Text('忘记密码？')
                .fontSize(12)
                .fontColor($r('sys.color.ohos_id_color_text_tertiary'))
                .width('100%')
                .textAlign(TextAlign.End)
                .onClick(() => {
                  this.getUIContext().getPromptAction().showToast({ message: '功能开发中' })
                })
            }
            this.AgreeRow()
          }
          .width('90%')
          .margin({ top: 25 })
        }
        .width('100%')
        .height('100%')
      }
    }
    .title(this.isRegister ? '注册' : '登录')
    .backgroundColor($r('sys.color.ohos_id_color_sub_background'))
    // 未登录点返回（系统返回键/手势）：切到「我的」页后放行默认出栈
    // 首次开屏或任意未登录场景下，用户放弃登录返回时都不回首页，而是落到「我的」
    .onBackPressed(() => {
      if (!this.authViewModel.isLogin) {
        this.onLoginCancel()
      }
      return false
    })
  }

  @Builder
  TopMessage() {
    Column({ space: 8 }) {
      Text('欢迎回来').fontSize(32).fontWeight(FontWeight.Bold)
        .fontColor($r('sys.color.ohos_id_color_text_primary'))
      Text(this.isRegister ? '创建账号，开启购物之旅' : '登录后享受更多会员服务')
        .fontSize(14)
        .fontColor($r('sys.color.ohos_id_color_text_secondary'))
    }
    .width('90%')
    .alignItems(HorizontalAlign.Start)
    .margin({ top: 24, bottom: 24 })
  }

  @Builder
  TabBar() {
    Row() {
      this.TabItem('登录')
      this.TabItem('注册')
    }
    .width('90%')
  }

  @Builder
  TabItem(name: string) {
    Column({ space: 6 }) {
      Text(name)
        .fontSize(17)
        .fontWeight((name === '注册') === this.isRegister ? 700 : 400)
        .fontColor((name === '注册') === this.isRegister ? Color.Blue :
          $r('sys.color.ohos_id_color_text_tertiary'))
      Row()
        .width(30)
        .height(3)
        .borderRadius(2)
        .backgroundColor((name === '注册') === this.isRegister ? Color.Blue : Color.Transparent)
    }
    .layoutWeight(1)
    .onClick(() => {
      this.isRegister = name === '注册'
    })
  }

  @Builder
  InputCard(icon:
    Resource, placeholder:
    string, text:
    string, isPassword:
    boolean, onChange:
    (v: string) => void
  ) {
    Row({ space: 10 }) {
      SymbolGlyph(icon)
        .fontSize(20)
        .fontColor(['#999'])
      TextInput({ placeholder: placeholder, text: text })
        .type(isPassword ? InputType.Password : InputType.Normal)
        .fontSize(15)
        .layoutWeight(1)
        .showPasswordIcon(false)
        .onChange(onChange)
        .backgroundColor('#fff')
    }
    .width('100%')
    .height(50)
    .padding({ left: 15, right: 15 })
    .backgroundColor('#fff')
    .borderRadius(15)
  }

  @Builder
  PasswordCard() {
    Row({ space: 10 }) {
      SymbolGlyph($r('sys.symbol.lock_fill'))
        .fontSize(20)
        .fontColor(['#999'])
      TextInput({ placeholder: '请输入密码', text: this.password })
        .type(this.isPasswordShow ? InputType.Normal : InputType.Password)
        .fontSize(15)
        .backgroundColor('#fff')
        .layoutWeight(1)
        .showPasswordIcon(false)
        .onChange((v: string) => {
          this.password = v
        })
      SymbolGlyph(this.isPasswordShow ? $r('sys.symbol.eye_slash') : $r('sys.symbol.eye'))
        .fontSize(20)
        .fontColor(['#999'])
        .onClick(() => {
          this.isPasswordShow = !this.isPasswordShow
        })
    }
    .width('100%')
    .height(50)
    .padding({ left: 15, right: 15 })
    .backgroundColor('#fff')
    .borderRadius(15)
  }

  @Builder
  SubmitButton() {
    Button(this.authViewModel.isLoading ? '' : (this.isRegister ? '注 册' : '登 录')) //  二次三目运算符
      .width('100%')
      .height(48)
      .borderRadius(24)
      .backgroundColor(Color.Blue)
      .fontSize(17)
      .fontWeight(600)
      .fontColor('#fff')
      .margin({ top: 15, bottom: 10 })
      .enabled(!this.authViewModel.isLoading)
      .opacity(this.authViewModel.isLoading ? 0.6 : 1)
      .onClick(() => {
        this.handleSubmit()
      })
  }

  @Builder
  AgreeRow() {
    Row({ space: 4 }) {
      Checkbox()
        .select(this.isAgree)
        .width(16)
        .height(16)
        .onChange((v: boolean) => {
          this.isAgree = v
        })
      Text('我已阅读并同意')
        .fontSize(12)
        .fontColor($r('sys.color.ohos_id_color_text_tertiary'))
      Text('《用户协议》和《隐私政策》')
        .fontSize(12)
        .fontColor(Color.Blue)
    }
    .width('100%')
    .justifyContent(FlexAlign.Center)
    .margin({ top: 5 })
  }

  private handleSubmit(): void {
    if (!this.username || !this.password) {
      this.getUIContext().getPromptAction().showToast({ message: '请输入账号和密码' })
      return
    }
    if (this.isRegister && this.password !== this.confirmPassword) {
      this.getUIContext().getPromptAction().showToast({ message: '两次输入的密码不一致' })
      return
    }
    if (!this.isAgree) {
      this.getUIContext().getPromptAction().showToast({ message: '请先阅读并同意用户协议' })
      return
    }
    const vm = this.authViewModel
    const p = this.isRegister ? vm.register(this.username, this.password, this.username) :
      vm.login(this.username, this.password)
    p.then((ok: boolean) => {
      if (ok) {
        this.getUIContext().getPromptAction().showToast({ message: this.isRegister ? '注册成功' : '登录成功' })
        this.onLoginSuccess() // 通知首页加载数据（开屏未登录时首页跳过了自动加载）
        this.navStack.pop()
      } else {
        this.getUIContext().getPromptAction().showToast({ message: this.authViewModel.errorMsg || '操作失败' })
      }
    })
  }
}

