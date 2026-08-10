import {
  clearToken,
  clearUserInfo,
  getAccessToken,
  getUserInfo,
  setAccessToken,
  setUserInfo
} from '../common/ApiConfig';
import { AuthModel } from '../model/AuthModel';
import { AuthRepository } from '../repository/AuthRepository';

@ObservedV2
export class AuthViewModel {
  @Trace isLogin: boolean = false // 当前是否已登录
  @Trace currentUser: AuthModel | undefined = undefined // 当前登录用户，未登录时为 undefined
  @Trace isLoading: boolean = false //  控制按钮 loading 态
  @Trace errorMsg: string = '' //  错误提示信息

  constructor() {
    this.restoreSession()
  }

  //  登录
  async login(username: string, password: string): Promise<boolean> {
    this.isLoading = true
    this.errorMsg = ''
    try {
      const user = await AuthRepository.login(username, password) //  直接调类
      setAccessToken(user.accessToken)
      setUserInfo(user)
      this.currentUser = user
      this.isLogin = true
      return true
    } catch (err) {
      this.errorMsg = (err as Error).message
      return false
    } finally {
      this.isLoading = false
    }
  }


  async register(username: string, password: string, nickname: string): Promise<boolean> {
    this.isLoading = true
    this.errorMsg = ''
    try {
      await AuthRepository.register(username, password, nickname) //  直接调类中的register方法
      return await this.login(username, password) //  自动登录 拿 token
    } catch (err) {
      this.errorMsg = (err as Error).message
      return false
    } finally {
      this.isLoading = false
    }
  }


  async uploadAvatar(data: ArrayBuffer, fileName: string): Promise<boolean> {
    this.isLoading = true
    this.errorMsg = ''
    try {
      const user = await AuthRepository.uploadAvatar(data, fileName)
      this.currentUser = user
      setUserInfo(user)
      // 注意：这里不置 isLogin —— 换头像与登录态无关，登录态由 token 生命周期决定
      return true
    } catch (err) {
      this.errorMsg = (err as Error).message
      return false
    } finally {
      this.isLoading = false
    }
  }

  async updateNickname(newName: string): Promise<boolean> {
    this.isLoading = true
    this.errorMsg = ''
    try {
      const user = await AuthRepository.modify(newName)
      this.currentUser = user
      setUserInfo(user)
      // 注意：这里不置 isLogin —— 改昵称与登录态无关，登录态由 token 生命周期决定
      return true
    } catch (err) {
      this.errorMsg = (err as Error).message
      return false
    } finally {
      this.isLoading = false
    }
  }

  logout(): void {
    AuthRepository.logout()
    clearToken()
    clearUserInfo()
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


  private restoreSession(): void {
    const token = getAccessToken()
    const user = getUserInfo()
    if (token && user) {
      this.isLogin = true
      this.currentUser = user
      this.validateSession() //  异步验证：过期自动刷新；刷新失败 HttpClient 已清 token，这里复位内存态
    }
  }

  private async validateSession(): Promise<void> {
    try {
      const fresh = await AuthRepository.getProfile()
      this.currentUser = fresh
      setUserInfo(fresh) //  同步最新昵称/头像
    } catch (err) {
      this.isLogin = false
      this.currentUser = undefined
    }
  }
}
