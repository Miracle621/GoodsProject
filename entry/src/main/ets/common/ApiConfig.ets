import { PersistenceV2 } from '@kit.ArkUI'
import { AuthModel } from '../model/AuthModel'

// API 基础配置：测试环境
// 服务器根地址（/health 健康检查用）与业务前缀（/api/v1）分开维护
export const SERVER_ROOT: string = 'https://mall-demo.api.66ccff.love'

export const BASE_URL: string = `${SERVER_ROOT}/api/v1`

const TOKEN_KEY: string = 'auth_token'

@ObservedV2
class TokenStore {
  @Trace token: string = ''
  @Trace refreshToken: string = ''
}

// 读取持久化的 Token（未登录过返回 ''）
export function getAccessToken() {
  const store = PersistenceV2.connect(TokenStore, TOKEN_KEY, () => new TokenStore())
  return store ? store.token : ''
}

// 读取持久化的 refresh_token（用于 1002 后自动换新）
export function getRefreshToken() {
  const store = PersistenceV2.connect(TokenStore, TOKEN_KEY, () => new TokenStore())
  return store ? store.refreshToken : ''
}

// 写入 Token 并落盘，下次冷启动可恢复
export function setAccessToken(token: string) {
  const store = PersistenceV2.connect(TokenStore, TOKEN_KEY, () => new TokenStore())
  if (store) {
    store.token = token
    PersistenceV2.save(TOKEN_KEY)
  }
}

// 写入 refresh_token（登录成功后保存，刷新换新 access_token 时更新）
export function setRefreshToken(token: string) {
  const store = PersistenceV2.connect(TokenStore, TOKEN_KEY, () => new TokenStore())
  if (store) {
    store.refreshToken = token
    PersistenceV2.save(TOKEN_KEY)
  }
}

// 清除 Token（登出 / 刷新失败时调用）
export function clearToken() {
  const store = PersistenceV2.connect(TokenStore, TOKEN_KEY, () => new TokenStore())
  if (store) {
    store.token = ''
    store.refreshToken = ''
    PersistenceV2.save(TOKEN_KEY)
  }
}


const USER_KEY: string = 'auth_user'

@ObservedV2
class UserStore {
  @Trace user: AuthModel = new AuthModel(0, '', '', '')
}

export function getUserInfo(): AuthModel | undefined {
  const store = PersistenceV2.connect(UserStore, USER_KEY, () => new UserStore())
  return store && store.user.id > 0 ? store.user : undefined
}

export function setUserInfo(user: AuthModel): void {
  const store = PersistenceV2.connect(UserStore, USER_KEY, () => new UserStore())
  if (store) {
    store.user = user
    PersistenceV2.save(USER_KEY)
  }
}

export function clearUserInfo(): void {
  const store = PersistenceV2.connect(UserStore, USER_KEY, () => new UserStore())
  if (store) {
    store.user = new AuthModel(0, '', '', '')
  }
  PersistenceV2.save(USER_KEY)
}


export function resolveUrl(path: string): string {
  return path.startsWith('http') ? path : `${SERVER_ROOT}${path}`
}

// 受保护接口统一携带的鉴权请求头
export function authHeader(): Record<string, string> {
  return { 'Authorization': `Bearer ${getAccessToken()}` }
}



