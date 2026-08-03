import { AuthModel } from '../model/AuthModel';

/**
 * 登录/登出视图模型
 *
 * 用于模拟用户的登录与登出流程，内置一个测试账号 admin/123456。
 * 状态通过 @ObservedV2 + @Trace 管理，页面可直接响应状态变化。
 */
@ObservedV2
export class AuthViewModel {
  @Trace isLogin: boolean = false                       // 当前是否已登录
  @Trace currentUser: AuthModel | undefined = undefined // 当前登录用户，未登录时为 undefined
  private adminAccount: AuthModel = new AuthModel('1', 'admin', '123456', '商城用户') // 内置模拟账号

  /**
   * 构造方法：初始化模拟数据
   */
  constructor() {
    this.initData()
  }

  /**
   * 初始化内置模拟账号
   */
  private initData(): void {
    this.adminAccount = new AuthModel('1', 'admin', '123456', '商城用户')
  }

  /**
   * 模拟登录
   *
   * 校验账号密码是否与内置账号一致，通过 setTimeout 延迟 1s 模拟网络请求。
   * 登录成功后回填 currentUser 并将 isLogin 置为 true。
   *
   * @param username 登录账号
   * @param password 登录密码
   * @returns Promise<boolean> 登录是否成功
   */
  login(username: string, password: string): Promise<boolean> {
    return new Promise<boolean>((resolve) => {
      setTimeout(() => {
        if (username === this.adminAccount.username && password === this.adminAccount.password) {
          this.isLogin = true
          this.currentUser = this.adminAccount
          resolve(true)
        } else {
          this.isLogin = false
          this.currentUser = undefined
          resolve(false)
        }
      }, 1000)
    })
  }

  /**
   * 模拟登出
   *
   * 清空当前登录用户并将登录状态置为 false。
   */
  logout(): void {
    this.isLogin = false
    this.currentUser = undefined
  }

  /**
   * 判断当前是否已登录
   *
   * @returns 当前是否已登录
   */
  isLoggedIn(): boolean {
    return this.isLogin
  }

  /**
   * 获取当前登录用户
   *
   * @returns 当前登录用户，未登录时返回 undefined
   */
  getUser(): AuthModel | undefined {
    return this.currentUser
  }
}
