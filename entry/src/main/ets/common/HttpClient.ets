import { http } from '@kit.NetworkKit'

/**
 * HTTP 客户端（数据访问层底层封装）
 *
 * 统一处理请求创建、超时与资源销毁（finally 中 destroy），
 * 上层 Repository 只负责 URL、请求参数与响应解析。
 *
 * 请求配置直接使用 SDK 的 http.HttpRequestOptions，保证对象字面量
 * 能对应到声明的接口，满足 ArkTS 严格模式要求。
 */
export class HttpClient {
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
