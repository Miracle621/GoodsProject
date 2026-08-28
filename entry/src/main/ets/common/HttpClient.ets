import { http } from '@kit.NetworkKit';
import { AuthRepository } from '../repository/AuthRepository';
import { clearToken, getAccessToken, getRefreshToken, setAccessToken } from './ApiConfig';

// 全局刷新锁：同一时刻只允许一个 /auth/refresh 请求在途，
// 多个并发 401 请求共享同一次刷新结果（Promise 去重）
let pendingRefresh: Promise<string> | null = null
// 会话彻底失效（refresh_token 也无法换新）时触发的全局处理器
// 由页面层注册（toast 提示 + 跳转登录页），HttpClient 只负责触发
let sessionExpiredHandler: (() => void) | null = null

// 会话彻底失效的专用异常：清 token + 通知 UI 后，用该异常拒绝原始请求，
// 调用方可在 catch 中通过 instanceof 区分「登录过期」与普通网络错误
export class SessionExpiredError extends Error {
  constructor(msg: string) {
    super(msg)
  }
}

// 注册会话过期全局处理器（应用入口处调用一次）
export function registerSessionExpiredHandler(handler: () => void): void {
  sessionExpiredHandler = handler
}

/**
 * 从响应头中按名称读取值
 *
 * 注意：http.HttpResponse.header 在 SDK 类型声明中为 Object（部分版本为 string），
 * 运行时实际是 JSON 格式字符串，如 '{"content-type":"application/json","X-New-Access-Token":"..."}'。
 * 因此先统一规范化：string 直接用，Object 用 JSON.stringify 转字符串。
 *
 * @param header http.HttpResponse.header（Object 或 string）
 * @param target 目标头名称，匹配不区分大小写（服务端大小写不保证）
 * @returns     命中返回该头值，未命中/解析失败返回空串
 */
function readHeader(header: Object | string, target: string): string {
  // 兼容 SDK 类型声明差异：统一转为 JSON 字符串再解析
  let headerStr = ''
  if (typeof header === 'string') {
    headerStr = header
  } else {
    try {
      headerStr = JSON.stringify(header)
    } catch (e) {
      headerStr = ''
    }
  }
  try {
    const obj = JSON.parse(headerStr) as Record<string, string | string[]>
    for (const key of Object.keys(obj)) {
      if (key.toLowerCase() === target.toLowerCase()) {
        const v = obj[key]
        if (typeof v === 'string') {
          return v
        }
        if (Array.isArray(v) && v.length > 0) {
          return String(v[0])
        }
      }
    }
  } catch (e) {
  }
  return ''
}

/**
 * 从响应体中提取业务错误码（统一响应格式 {code, message, data}）
 *
 * 解析失败（非 JSON / ArrayBuffer 等场景）返回 0，避免误判为 401
 */
function parseCode(result: string | Object | ArrayBuffer): number {
  try {
    const root = JSON.parse(result as string) as Record<string, Object>
    const c = root['code']
    return typeof c === 'number' ? c : 0
  } catch (e) {
    return 0
  }
}

/**
 * HTTP 客户端（数据访问层底层封装）
 *
 * - request()    ：裸请求，不携带鉴权、不参与刷新逻辑（register / login / refresh 自身用）
 * - authRequest()：受保护接口统一入口，自动携带令牌，并处理「滑动续期」与「401 自动刷新重放」
 *
 * 上层 Repository 只负责 URL、请求参数与响应解析。
 * 请求配置直接使用 SDK 的 http.HttpRequestOptions，保证对象字面量
 * 能对应到声明的接口，满足 ArkTS 严格模式要求。
 */
export class HttpClient {
  // 服务端约定：未登录或登录态失效（HTTP 401）
  private static readonly TOKEN_INVALID_CODE: number = 1002
  // 滑动续期响应头：access_token 剩余有效期不足一半时，服务端在响应头下发新令牌
  private static readonly NEW_TOKEN_HEADER: string = 'X-New-Access-Token'

  /**
   * 受保护接口统一入口
   *
   * 流程：
   * 1. 自动附加 Authorization: Bearer <access_token>（无 token 时不加，兼容登录前调用）
   * 2. 发起请求
   * 3. 响应后检查 X-New-Access-Token 响应头：存在即替换本地令牌（滑动续期，用户无感知）
   * 4. 响应体 code === 1002 且本次未重试过 → 尝试刷新令牌后重放原请求
   * 5. 其余情况原样返回响应，由 Repository 自行解析
   *
   * @param url     完整请求地址
   * @param config  请求配置（method / header / extraData / multiFormDataList 等）
   * @param retried 内部标记：是否已因 401 刷新重放过一次（防止无限重试），调用方无需传
   */
  authRequest(url: string, config: http.HttpRequestOptions, retried: boolean = false): Promise<http.HttpResponse> {
    // 1. 合并调用方传入的 header（保留 Content-type 等业务头），并附加鉴权头
    const header: Record<string, string> = {}
    const origin = config.header
    if (origin) {
      Object.keys(origin).forEach((key: string) => {
        header[key] = (origin as Record<string, string>)[key]
      })
    }
    const token = getAccessToken()
    if (token !== '') {
      header['Authorization'] = `Bearer ${token}`
    }
    config.header = header

    // 2. 发起真实请求
    return this.request(url, config).then((response: http.HttpResponse) => {
      // 3. 滑动续期：响应头携带 X-New-Access-Token 则替换本地令牌
      const newToken = readHeader(response.header, HttpClient.NEW_TOKEN_HEADER)
      if (newToken !== '') {
        setAccessToken(newToken)
      }

      // 4. 登录态失效（1002）：
      //    - 未重试过 → 刷新后重放原请求
      //    - 已重试过仍 1002 → 新 access_token 同样失效（如账号被封/令牌被吊销），
      //      清令牌 + 通知 UI 跳登录页，拒绝本次请求，避免用户卡在「假登录」态
      if (parseCode(response.result) === HttpClient.TOKEN_INVALID_CODE) {
        if (!retried) {
          return this.refreshAndRetry(url, config)
        }
        this.expireSession()
        return Promise.reject(new SessionExpiredError('登录已过期'))
      }
      return response
    })
  }

  /**
   * 401 处理：用 refresh_token 换新 access_token 后重放原请求
   *
   * - 无 refresh_token（从未登录/已清除）→ 直接判定会话过期
   * - 并发去重：多个请求同时 401 时只发起一次 /auth/refresh，其余等待同一 Promise
   * - 刷新成功 → 写入新令牌 → 重放原请求（retried=true，至多重试一次）
   * - 刷新失败（refresh_token 过期 / 账号禁用）→ 清令牌 + 触发全局处理器 + 拒绝请求
   */
  private refreshAndRetry(url: string, config: http.HttpRequestOptions): Promise<http.HttpResponse> {
    // 没有 refresh_token，无法自救 → 直接判过期
    if (getRefreshToken() === '') {
      this.expireSession()
      return Promise.reject(new SessionExpiredError('登录已过期'))
    }

    // 并发去重：同一时刻只允许一个刷新请求在途
    if (pendingRefresh === null) {
      pendingRefresh = AuthRepository.refresh().then((token: string) => {
        setAccessToken(token)
        return token
      }).catch((err: Error) => {
        // 刷新失败（refresh_token 过期/账号禁用）→ 清令牌 + 通知 UI 跳登录页
        this.expireSession()
        throw new SessionExpiredError(err.message)
      }).finally(() => {
        pendingRefresh = null // 无论成败都复位，下次 401 可重新发起刷新
      })
    }

    // 等待本次刷新完成，再用新令牌重放原请求
    return pendingRefresh.then(() => {
      return this.authRequest(url, config, true)
    })
  }

  // 会话彻底失效：清除本地令牌 + 触发全局处理器（由页面层实现 toast + 跳转登录页）
  private expireSession(): void {
    clearToken()
    if (sessionExpiredHandler) {
      sessionExpiredHandler()
    }
  }

  /**
   * 裸请求：统一处理请求创建、超时与资源销毁（finally 中 destroy）
   *
   * 仅限无需鉴权/无需刷新逻辑的接口（register / login / refresh 自身），
   * 受保护接口一律走 authRequest
   */
  request(url: string, config: http.HttpRequestOptions): Promise<http.HttpResponse> {
    return new Promise((resolve, reject) => {
      const req = http.createHttp()
      req.request(url, config).then((response: http.HttpResponse) => {
        resolve(response)
      }).catch((err: Error) => {
        reject(err)
      }).finally(() => {
        req.destroy()
      })
    })
  }
}

/** 全局共享的 HTTP 客户端实例 */
export const httpClient: HttpClient = new HttpClient()
