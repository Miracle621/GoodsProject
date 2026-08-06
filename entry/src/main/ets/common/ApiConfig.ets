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
}

export function getAccessToken() {
  const store = PersistenceV2.connect(TokenStore, TOKEN_KEY, () => new TokenStore())
  return store ? store.token : ''
}

export function setAccessToken(token: string) {
  const store = PersistenceV2.connect(TokenStore, TOKEN_KEY, () => new TokenStore())
  if (store) {
    store.token = token
    PersistenceV2.save(TOKEN_KEY)
  }
}

export function clearAccessToken() {
  const store = PersistenceV2.connect(TokenStore, TOKEN_KEY, () => new TokenStore())
  if (store) {
    store.token = ''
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

