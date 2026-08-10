import { BASE_URL } from '../common/ApiConfig';
import { httpClient } from '../common/HttpClient';
import { FeedAuthor, FeedPage, FeedPost } from '../model/FeedModel';
import { http } from '@kit.NetworkKit';

export class FeedRepository {
  // POST /feed/posts/:id/like —— 点赞切换（无请求体），返回最新状态
  static toggleLike(id: number): Promise<boolean> {
    return new Promise((res, rej) => {
      httpClient.authRequest(
        `${BASE_URL}/feed/posts/${id}/like`,
        { method: http.RequestMethod.POST }
      ).then((response: http.HttpResponse) => {
        const root: object = JSON.parse(response.result as string)
        const code = FeedRepository.readNumber(root, 'code')
        const msg = FeedRepository.readString(root, 'message')
        if (code === 0) {
          const data = (root as Record<string, object>)['data'] as object
          res(FeedRepository.readBoolean(data, 'liked')) // data: { liked: true }
        } else {
          rej(new Error(msg))
        }
      }).catch((err: Error) => {
        console.error(`[Feed] toggleLike failed: ${err.message}`)
        rej(new Error('网络异常，请稍后重试'))
      })

    })
  }

  // GET /feed/posts?page=1&size=10 —— 时间线列表
  static getFeedPost(post: number, size: number): Promise<FeedPage> {
    return new Promise((res, rej) => {
      httpClient.authRequest(
        `${BASE_URL}/feed/posts?page=${post}&size=${size}`,
        { method: http.RequestMethod.GET }
      ).then((response: http.HttpResponse) => {
        const root: object = JSON.parse(response.result as string)
        const code: number = FeedRepository.readNumber(root, 'code')
        const msg: string = FeedRepository.readString(root, 'message')
        if (code === 0) {
          const data = (root as Record<string, object>)['data'] as object
          res(FeedRepository.parseFeedPage(data))
        } else {
          rej(new Error(msg)) // 业务错误码（3001/1002...）直接抛 message
        }
      }).catch((err: Error) => {
        console.error(`[Feed] getFeedList failed: ${err.message}`)
        rej(new Error('网络异常，请稍后重试')) // 网络层错误统一文案
      })
    });
  }

  // author 对象解析
  static parseFeedAuthor(data: object): FeedAuthor {
    const Author = new FeedAuthor()
    Author.id = FeedRepository.readNumber(data, 'id')
    Author.username = FeedRepository.readString(data, 'username')
    Author.nickname = FeedRepository.readString(data, 'nickname')
    Author.avatar = FeedRepository.readString(data, 'avatar');
    return Author;
  }

  // 单条动态解析（核心：snake_case → camelCase 映射）
  static parseFeedPost(data: object): FeedPost {
    const images = FeedRepository.readStringArray(data, 'images')
    const rawAuthor = (data as Record<string, object>)['author']
    const author = rawAuthor ? FeedRepository.parseFeedAuthor(rawAuthor as object) : new FeedAuthor()
    const post = new FeedPost(
      FeedRepository.readNumber(data, 'id'),
      author,
      FeedRepository.readString(data, 'content'),
      images.length, // imagesCount 由数组长度推导
      FeedRepository.readNumber(data, 'like_count'),
      FeedRepository.readNumber(data, 'comment_count'),
      FeedRepository.readBoolean(data, 'liked'),
      FeedRepository.readString(data, 'created_at')
    )
    post.imagesUrl = images // 构造函数不含该参数，解析后二次赋值
    return post;
  }

  // 分页结构解析
  static parseFeedPage(data: object): FeedPage {
    const page = new FeedPage()
    page.total = FeedRepository.readNumber(data, 'total')
    page.page = FeedRepository.readNumber(data, 'page')
    page.size = FeedRepository.readNumber(data, 'size')
    page.hasMore = FeedRepository.readBoolean(data, 'has_more')
    const rawItems = (data as Record<string, object>)['items']
    if (Array.isArray(rawItems)) {
      const items = rawItems as Array<object>
      for (const item of items) {
        page.items.push(FeedRepository.parseFeedPost(item))
      }
    }
    return page;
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

  private static readBoolean(obj: object, key: string): boolean {
    const value = (obj as Record<string, object>)[key]
    return typeof value === 'boolean' ? value : false
  }


  // 安全读取字符串数组
  private static readStringArray(obj: object, key: string): string[] {
    const value = (obj as Record<string, object>)[key]
    if (Array.isArray(value)) {
      const arr = value as Array<object>
      const result: string[] = []
      for (const item of arr) {
        if (typeof item === 'string') {
          result.push(item)
        }
      }
      return result
    }
    return []
  }
}