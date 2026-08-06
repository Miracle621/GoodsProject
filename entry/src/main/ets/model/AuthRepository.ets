import { AuthModel } from './AuthModel';
import { http } from '@kit.NetworkKit';
import { BASE_URL, getAccessToken } from '../common/ApiConfig';

//  网络层：登录/注册
export class AuthRepository {
  // 解析 /user/profile 等接口返回的用户对象（开屏验证 Token 时也复用）
  static parseUser(data: object): AuthModel {
    const user = new AuthModel()
    user.id = AuthRepository.readNumber(data, 'id')
    user.username = AuthRepository.readString(data, 'username')
    user.nickname = AuthRepository.readString(data, 'nickname')
    user.avatarUrl = AuthRepository.readString(data, 'avatar')
    user.status = AuthRepository.readNumber(data, 'status')
    user.created_at = AuthRepository.readString(data,'created_at')
    return user;
  }

  //  POST /auth/register
  static register(username: string, password: string, nickname?: string): Promise<AuthModel> {
    return new Promise((res, rej) => {
      const req = http.createHttp()
      req.request(
        `${BASE_URL}/auth/register`,
        {
          method: http.RequestMethod.POST,
          header: { 'Content-type': 'application/json' },
          extraData: JSON.stringify({ username: username, password: password, nickname: nickname })
        }
      ).then((response: http.HttpResponse) => {
        const root: object = JSON.parse(response.result as string)
        const code = AuthRepository.readNumber(root, 'code')
        const msg = AuthRepository.readString(root, 'message')

        if (code === 0) {
          const data = (root as Record<string, object>)['data'] as object
          res(AuthRepository.parseUser(data))
        } else {
          rej(new Error(msg))
        }
      }).catch((err: Error) => {
        console.error(`[Auth] request failed: ${err.message}`)
        rej(new Error('网络异常，请稍后重试'))
      }).finally(() => {
        req.destroy()
      })
    })
  }

  // POST /auth/login
  static login(username: string, password: string): Promise<AuthModel> {
    return new Promise((res, rej) => {
      const req = http.createHttp()
      req.request(
        `${BASE_URL}/auth/login`,
        {
          method: http.RequestMethod.POST,
          header: { 'Content-type': 'application/json' },
          extraData: JSON.stringify({ username: username, password: password })
        }
      ).then((response: http.HttpResponse) => {
        //  字符串转对象(反序列化)  使用 JSON.parse 把这个字符串“翻译”成 ArkTS 能够操作的字典对象 root
        const root: object = JSON.parse(response.result as string)
        const code = AuthRepository.readNumber(root, 'code')
        const msg = AuthRepository.readString(root, 'message')
        // 判断“业务”是否成功
        if (code === 0) {
          //  提取核心数据并 Resolve
          const data = (root as Record<string, object>)['data'] as object
          const token = AuthRepository.readString(data, 'access_token')
          const user = AuthRepository.parseUser(data['user'] as object)
          user.accessToken = token
          res(user)
        } else {
          // 5. 业务失败抛出异常 (rej)
          rej(new Error(msg))
        }
      }).catch((err: Error) => {
        console.error(`[Auth] login failed: ${err.message}`)
        rej(new Error('网络异常，请稍后再试'))
      }).finally(() => {
        req.destroy()
      })
    })
  }

  //  POST /auth/logout
  static logout(): void {
    const req = http.createHttp()
    req.request(
      `${BASE_URL}/auth/logout`,
      {
        method: http.RequestMethod.POST,
        header: {
          'Content-type': 'application/json',
          Authorization: `Bearer ${getAccessToken()}`
        }
      }
    ).catch((e: Error) => {
      console.log('登出失败' + e)
    }).finally(() => {
      req.destroy()
    })
  }

  //  从一个未知的 JSON 对象中安全地提取一个数字字段。如果该字段不存在、为空（null）、或者类型不是数字，它会安全地返回默认值 0，从而防止程序崩溃
  private static readNumber(obj: object, key: string): number {
    const value = (obj as Record<string, object>)[key]
    return typeof value === 'number' ? value : 0
  }

  private static readString(obj: object, key: string): string {
    const value = (obj as Record<string, object>)[key]
    return typeof value === 'string' ? value : ''
  }
}
