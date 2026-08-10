import { AuthModel } from '../model/AuthModel';
import { http } from '@kit.NetworkKit';
import { httpClient } from '../common/HttpClient';
import { BASE_URL, getRefreshToken, setRefreshToken } from '../common/ApiConfig';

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
    user.created_at = AuthRepository.readString(data, 'created_at')
    return user;
  }

  // GET /user/profile：开屏验证令牌有效性 / 拉取最新用户信息（authRequest 自动带 Authorization）
  static getProfile(): Promise<AuthModel> {
    return new Promise((res, rej) => {
      httpClient.authRequest(
        `${BASE_URL}/user/profile`,
        { method: http.RequestMethod.GET }
      ).then((response: http.HttpResponse) => {
        const root: object = JSON.parse(response.result as string)
        const code = AuthRepository.readNumber(root, 'code')
        const msg = AuthRepository.readString(root, 'message')
        if (code === 0) {
          res(AuthRepository.parseUser((root as Record<string, object>)['data'] as object))
        } else {
          rej(new Error(msg))
        }
      }).catch((err: Error) => {
        console.error(`[Auth] getProfile failed: ${err.message}`)
        rej(new Error('验证登录态失败'))
      })
    })
  }

  //  POST /auth/register
  static register(username: string, password: string, nickname?: string): Promise<AuthModel> {
    return new Promise((res, rej) => {
      httpClient.request(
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
      })
    })
  }

  // POST /auth/login
  static login(username: string, password: string): Promise<AuthModel> {
    return new Promise((res, rej) => {
      httpClient.request(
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
          const refreshToken = AuthRepository.readString(data, 'refresh_token') //  新增
          const user = AuthRepository.parseUser(data['user'] as object)
          user.accessToken = token
          setRefreshToken(refreshToken) // 新增：登录即持久化，供 401 自动刷新
          res(user)
        } else {
          // 5. 业务失败抛出异常 (rej)
          rej(new Error(msg))
        }
      }).catch((err: Error) => {
        console.error(`[Auth] login failed: ${err.message}`)
        rej(new Error('网络异常，请稍后再试'))
      })
    })
  }

  //  POST /auth/logout
  static logout(): void {
    httpClient.authRequest(
      `${BASE_URL}/auth/logout`,
      {
        method: http.RequestMethod.POST,
        header: { 'Content-type': 'application/json' }
      }
    ).catch((e: Error) => {
      console.log('登出失败' + e)
    })
  }

  //  PUT /user/profile
  static modify(nickname: string, avatar?: string): Promise<AuthModel> {
    return new Promise((res, rej) => {
      const body: Record<string, string> = { "nickname": nickname }
      if (avatar && avatar !== '') {
        body['avatar'] = avatar
      }
      httpClient.authRequest(
        `${BASE_URL}/user/profile`,
        {
          method: http.RequestMethod.PUT,
          header: { 'Content-type': 'application/json' },
          extraData: JSON.stringify(body)
        }
      ).then((resp: http.HttpResponse) => {
        const root: object = JSON.parse(resp.result as string)
        const code = AuthRepository.readNumber(root, 'code')
        const msg = AuthRepository.readString(root, 'message')
        if (code === 0) {
          const data = (root as Record<string, object>)['data'] as object
          res(AuthRepository.parseUser(data))
        } else {
          rej(new Error(msg))
        }
      }).catch((err: Error) => {
        console.error(`[Auth] modify profile failed: ${err.message}`)
        rej(new Error('网络异常，请稍后再试'))
      })
    })
  }

  // POST /user/avatar：上传头像（multipart/form-data，文件字段名 avatar）
  static uploadAvatar(data: ArrayBuffer, fileName: string): Promise<AuthModel> {
    const formData: http.MultiFormData = {
      name: 'avatar',
      contentType: 'image/jpeg',
      data: data,
      remoteFileName: fileName
    }
    return new Promise((res, rej) => {
      httpClient.authRequest(
        `${BASE_URL}/user/avatar`,
        {
          method: http.RequestMethod.POST,
          header: { 'Content-type': 'multipart/form-data' },
          multiFormDataList: [formData]
        }
      ).then((resp: http.HttpResponse) => {
        const root: object = JSON.parse(resp.result as string)
        const code = AuthRepository.readNumber(root, 'code')
        const msg = AuthRepository.readString(root, 'message')
        if (code === 0) {
          res(AuthRepository.parseUser((root as Record<string, object>)['data'] as object))
        } else {
          rej(new Error(msg))
        }
      }).catch((err: Error) => {
        console.error(`[Auth] upload avatar failed: ${err.message}`)
        rej(new Error('上传失败，请稍后重试'))
      })
    })
  }

  //  POST /auth/refresh
  static refresh(): Promise<string> {
    return new Promise((res, rej) => {
      httpClient.request(
        `${BASE_URL}/auth/refresh`,
        {
          method: http.RequestMethod.POST,
          header: { 'Content-type': 'application/json' },
          extraData: JSON.stringify({ refresh_token: getRefreshToken() })
        }
      ).then((response: http.HttpResponse) => {
        const root: object = JSON.parse(response.result as string)
        const code = AuthRepository.readNumber(root, 'code')
        const msg = AuthRepository.readString(root, 'message')
        if (code === 0) {
          const data = (root as Record<string, object>)['data'] as object
          res(AuthRepository.readString(data, 'access_token'))
        } else {
          rej(new Error(AuthRepository.readString(root, 'message')))
        }
      }).catch((err: Error) => {
        console.error(`[Auth] refresh failed: ${err.message}`)
        rej(new Error('刷新登录态失败'))
      })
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
