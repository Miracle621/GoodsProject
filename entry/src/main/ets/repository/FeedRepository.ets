import { BASE_URL } from '../common/ApiConfig';
import { httpClient } from '../common/HttpClient';
import { FeedAuthor, FeedComment, FeedCommentPage, FeedPage, FeedPost } from '../model/FeedModel';
import { http } from '@kit.NetworkKit';

export class FeedRepository {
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

  // 单条评论解析（snake_case → camelCase 映射）
  // 后端评论字段：id / post_id / author(FeedAuthor) / content / created_at
  // 与 FeedPost 的字段命名风格保持一致（createAt vs createdAt 属模型层既有命名，此处不动）
  static parseFeedComment(data: object): FeedComment {
    const rawAuthor = (data as Record<string, object>)['author']
    const author = rawAuthor ? FeedRepository.parseFeedAuthor(rawAuthor as object) : new FeedAuthor()
    const Comment = new FeedComment(
      FeedRepository.readNumber(data, 'id'),
      FeedRepository.readNumber(data, 'post_id'),
      author,
      FeedRepository.readString(data, 'content'),
      FeedRepository.readString(data, 'created_at')
    )
    return Comment
  }

  // 评论分页结构解析（统一分页：total / page / has_more + items 逐项解析）
  static parseFeedCommentPage(data: object): FeedCommentPage {
    const CommentPage = new FeedCommentPage()
    CommentPage.total = FeedRepository.readNumber(data, 'total')
    CommentPage.page = FeedRepository.readNumber(data, 'page')
    CommentPage.hasMore = FeedRepository.readBoolean(data, 'has_more')
    const rawItems = (data as Record<string, object>)['items']
    if (Array.isArray(rawItems)) {
      const items = rawItems as Array<object>
      for (const item of items) {
        CommentPage.items.push(FeedRepository.parseFeedComment(item))
      }
    }
    return CommentPage
  }


  //  POST /feed/posts —— 发布动态
  //  content 必填（1-500 字符），images 为图片 URL 数组（最多 9 张，通过 uploadImage 上传获得）
  //  成功返回服务端创建好的 FeedPost 对象（含 id/点赞评论数等，发布页可直接使用）
  static createPost(content: string, images: string[]): Promise<FeedPost> {
    return new Promise((res, rej) => {
      httpClient.authRequest(
        `${BASE_URL}/feed/posts`,
        {
          method: http.RequestMethod.POST,
          header: { 'Content-type': 'application/json' },
          extraData: JSON.stringify({ content: content, images: images })
        }
      ).then((response: http.HttpResponse) => {
        const root: object = JSON.parse(response.result as string)
        const code: number = FeedRepository.readNumber(root, 'code')
        const errorMsg: string = FeedRepository.readString(root, 'message')
        if (code === 0) {
          // 成功：data 为新动态对象，复用 parseFeedPost 转成 FeedPost
          const data = (root as Record<string, object>)['data'] as object
          res(FeedRepository.parseFeedPost(data))
        } else {
          // 业务失败：如 3003（发布过于频繁，10 秒限一条），直接抛服务端 message 供页面 toast
          rej(new Error(errorMsg))
        }
      }).catch((err: Error) => {
        console.error(`[Feed] createPost failed: ${err.message}`)
        rej(new Error('发布失败，请稍后重试'))
      })
    })
  }

  //  POST /upload/image —— 上传动态图片（multipart/form-data，文件字段名 file）
  //  成功返回图片的相对路径 URL（如 /static/images/xxx.png），发布动态时放入 images 数组
  //  注意：接口字段名是 file（头像接口才是 avatar），与 AuthRepository.uploadAvatar 不同
  static uploadImage(data: ArrayBuffer, fileName: string): Promise<string> {
    const formData: http.MultiFormData = {
      name: 'file',
      contentType: 'image/jpeg',
      data: data,
      remoteFileName: fileName
    }
    return new Promise((res, rej) => {
      httpClient.authRequest(
        `${BASE_URL}/upload/image`,
        {
          method: http.RequestMethod.POST,
          header: { 'Content-type': 'multipart/form-data' },
          multiFormDataList: [formData]
        }
      ).then((response: http.HttpResponse) => {
        const root: object = JSON.parse(response.result as string)
        const code: number = FeedRepository.readNumber(root, 'code')
        const errorMsg: string = FeedRepository.readString(root, 'message')
        if (code === 0) {
          // 成功：data = { url: "/static/images/xxx.png" }，把 url 字符串交给调用方
          const data = (root as Record<string, object>)['data'] as object
          res(FeedRepository.readString(data, 'url'))
        } else {
          // 业务失败：2201（类型不支持）/ 2202（图片过大），直接抛 message
          rej(new Error(errorMsg))
        }
      }).catch((err: Error) => {
        console.error(`[Feed] uploadImage failed: ${err.message}`)
        rej(new Error('上传失败，请稍后重试'))
      })
    })
  }

  //  GET /feed/posts/:id —— 动态详情
  //  返回单条动态对象（结构同时间线列表项），成功用 parseFeedPost 解析后 resolve
  //  注意：路径是 /feed/posts/（复数），与列表接口同资源，别漏 s
  static getPostDetail(id: number): Promise<FeedPost> {
    return new Promise((res, rej) => {
      httpClient.authRequest(
        `${BASE_URL}/feed/posts/${id}`,
        { method: http.RequestMethod.GET }
      ).then((response: http.HttpResponse) => {
        const root: object = JSON.parse(response.result as string)
        const code: number = FeedRepository.readNumber(root, 'code')
        const errorMsg: string = FeedRepository.readString(root, 'message')
        if (code === 0) {
          const data = (root as Record<string, object>)['data'] as object
          res(FeedRepository.parseFeedPost(data))
        } else {
          rej(new Error(errorMsg))
        }
      }).catch((err: Error) => {
        console.error(`[Feed] getPostDetail failed: ${err.message}`)
        rej(new Error('网络异常，请稍后重试'))
      })
    })
  }

  //  GET /feed/posts/:id/comments?page=1&size=10 —— 评论列表（时间正序，最早在前）
  //  返回统一分页结构 FeedCommentPage，成功解析 items 中每个评论对象
  static getComments(postId: number, page: number, size: number): Promise<FeedCommentPage> {
    return new Promise((res, rej) => {
      httpClient.authRequest(
        `${BASE_URL}/feed/posts/${postId}/comments?page=${page}&size=${size}`,
        { method: http.RequestMethod.GET }
      ).then((response: http.HttpResponse) => {
        const root: object = JSON.parse(response.result as string)
        const code: number = FeedRepository.readNumber(root, 'code')
        const errorMsg: string = FeedRepository.readString(root, 'message')
        if (code === 0) {
          const data = (root as Record<string, object>)['data'] as object
          res(FeedRepository.parseFeedCommentPage(data))
        } else {
          rej(new Error(errorMsg))
        }
      }).catch((err: Error) => {
        console.error(`[Feed] getComments failed: ${err.message}`)
        rej(new Error('网络异常，请稍后重试'))
      })
    })
  }

  //  POST /feed/posts/:id/comments —— 发表评论
  //  content 必填（1-200 字符），成功返回服务端创建好的 FeedComment 对象
  static addComment(postId: number, content: string): Promise<FeedComment> {
    return new Promise((res, rej) => {
      httpClient.authRequest(
        `${BASE_URL}/feed/posts/${postId}/comments`,
        {
          method: http.RequestMethod.POST,
          header: { 'Content-type': 'application/json' },
          extraData: JSON.stringify({ content: content })
        }
      ).then((response: http.HttpResponse) => {
        const root: object = JSON.parse(response.result as string)
        const code: number = FeedRepository.readNumber(root, 'code')
        const errorMsg: string = FeedRepository.readString(root, 'message')
        if (code === 0) {
          const data = (root as Record<string, object>)['data'] as object
          res(FeedRepository.parseFeedComment(data))
        } else {
          rej(new Error(errorMsg))
        }
      }).catch((err: Error) => {
        console.error(`[Feed] addComment failed: ${err.message}`)
        rej(new Error('评论失败，请稍后重试'))
      })
    })
  }

  //  DELETE /feed/posts/:id/comments/:comment_id —— 删除评论（仅评论作者本人可删）
  //  成功无业务数据（data: null），只需校验 code === 0 后 resolve
  static deleteComment(postId: number, commentId: number): Promise<void> {
    return new Promise((res, rej) => {
      httpClient.authRequest(
        `${BASE_URL}/feed/posts/${postId}/comments/${commentId}`,
        { method: http.RequestMethod.DELETE }
      ).then((response: http.HttpResponse) => {
        const root: object = JSON.parse(response.result as string)
        const code: number = FeedRepository.readNumber(root, 'code')
        const errorMsg: string = FeedRepository.readString(root, 'message')
        if (code === 0) {
          res()
        } else {
          rej(new Error(errorMsg))
        }
      }).catch((err: Error) => {
        console.error(`[Feed] deleteComment failed: ${err.message}`)
        rej(new Error('删除失败，请稍后重试'))
      })
    })
  }

  //  DELETE /feed/posts/:id —— 删除动态（仅作者本人可删）
  //  成功无业务数据（data: null），只需校验 code === 0 后 resolve
  static deletePost(id: number): Promise<void> {
    return new Promise((res, rej) => {
      httpClient.authRequest(
        `${BASE_URL}/feed/posts/${id}`,
        { method: http.RequestMethod.DELETE }
      ).then((response: http.HttpResponse) => {
        const root: object = JSON.parse(response.result as string)
        const code: number = FeedRepository.readNumber(root, 'code')
        const errorMsg: string = FeedRepository.readString(root, 'message')
        if (code === 0) {
          res()
        } else {
          rej(new Error(errorMsg))
        }
      }).catch((err: Error) => {
        console.error(`[Feed] deletePost failed: ${err.message}`)
        rej(new Error('删除失败，请稍后重试'))
      })
    })
  }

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