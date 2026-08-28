import { FeedComment, FeedCommentPage, FeedPage, FeedPost } from '../model/FeedModel';
import { FeedRepository } from '../repository/FeedRepository';
import { getAccessToken } from '../common/ApiConfig';

@ObservedV2
export class FeedViewModel {
  private static readonly PAGE_SIZE: number = 10 //  后端默认分页大小

  @Trace currentPost: FeedPost | undefined = undefined //  详情页数据源
  // —— 评论列表状态（帖子级，切换帖子时由 loadComments 重置）——
  @Trace comments: FeedComment[] = []
  @Trace commentPage: number = 0 // 已加载页码，0 表示未加载
  @Trace commentHasMore: boolean = true
  @Trace commentLoading: boolean = false // 首屏加载（含下拉刷新）
  @Trace commentLoadingMore: boolean = false // 分页加载
  @Trace commentPublishing: boolean = false // 发表中，防连点
  // 评论代际号：切换帖子时递增，丢弃过期帖子在途的分页/加载响应（防跨帖串数据）
  private commentSeq: number = 0
  // 当前评论所属帖子 ID：publishComment 追加时校验，防止评论进错列表
  private commentPostId: number = 0
  @Trace posts: FeedPost[] = []
  @Trace page: number = 1 // 当前已加载页码
  @Trace hasMore: boolean = true //  是否还有下一页
  @Trace loading: boolean = false //  首屏/下拉刷新中（用于防重入 + 显示 loading）
  @Trace loadingMore: boolean = false //  上滑加载更多中
  @Trace errorMsg: string = '' //  最近一次错误信息（View 用它 toast，仿 AuthViewModel.errorMsg）
  constructor() {
    // 开屏登录态校验：无本地令牌时不自动拉取发现页数据
    // 与 HomeViewModel 保持一致，避免未登录冷启动时发起需鉴权请求
    // 触发会话过期处理器重复跳登录页（首页/发现模块接口均需登录）
    if (getAccessToken() !== '') {
      this.loadFirstPage()
    }
  }

  // 首屏 / 下拉刷新：重置到第 1 页
  loadFirstPage(): void {
    if (this.loading) {
      return
    }
    this.loading = true
    this.errorMsg = ''
    FeedRepository.getFeedPost(1, FeedViewModel.PAGE_SIZE).then((feedPage: FeedPage) => {
      this.posts = feedPage.items
      this.page = feedPage.page
      this.hasMore = feedPage.hasMore
    }).catch((err: Error) => {
      this.errorMsg = err.message
    }).finally(() => {
      this.loading = false
    })
  }

  // 上滑加载更多评论：防重入 + hasMore 兜底（骨架仿 loadMore）
  // 代际校验：在途请求返回时若已切换帖子（commentSeq 已变），丢弃响应不追加
  loadMoreComments(postId: number): void {
    if (!this.commentHasMore || this.commentLoading || this.commentLoadingMore) {
      return
    }
    const mySeq: number = this.commentSeq
    this.commentLoadingMore = true
    FeedRepository.getComments(postId, this.commentPage + 1, FeedViewModel.PAGE_SIZE)
      .then((page: FeedCommentPage) => {
        if (mySeq !== this.commentSeq) {
          return
        }
        this.comments = this.comments.concat(page.items) // 追加，勿覆盖
        this.commentPage = page.page
        this.commentHasMore = page.hasMore
      })
      .catch((err: Error) => {
        if (mySeq === this.commentSeq) {
          this.errorMsg = err.message
        }
      })
      .finally(() => {
        this.commentLoadingMore = false
      })
  }

  // 上滑加载更多：防重入 + hasMore 兜底
  loadMore(): void {
    if (!this.hasMore || this.loading || this.loadingMore) {
      return
    }
    this.loadingMore = true
    FeedRepository.getFeedPost(this.page + 1, FeedViewModel.PAGE_SIZE).then((feedPage: FeedPage) => {
      this.posts = this.posts.concat(feedPage.items) // 追加，勿覆盖
      this.page = feedPage.page
      this.hasMore = feedPage.hasMore
    }).catch((err: Error) => {
      this.errorMsg = err.message
    })
      .finally(() => {
        this.loadingMore = false
      })
  }

  // 点赞：乐观更新 + 服务端校正 + 失败回滚
  // 同一条动态在途时忽略重复点击，杜绝并发 toggle 导致计数漂移
  toggleLike(post: FeedPost): void {
    if (post.liking) {
      return
    }
    const from = post.isLike
    post.liking = true
    post.isLike = !from // 乐观切换
    post.likeCount += from ? -1 : 1
    FeedRepository.toggleLike(post.id)
      .then((liked: boolean) => {
        if (post.isLike !== liked) { // 与在途状态一致时无需调整
          post.isLike = liked // 以服务端返回为准
          post.likeCount = Math.max(0, post.likeCount + (liked ? 1 : -1))
        }
      })
      .catch((err: Error) => {
        post.isLike = from // 失败回滚
        post.likeCount = Math.max(0, post.likeCount + (from ? 1 : -1))
        this.errorMsg = err.message
      })
      .finally(() => {
        post.liking = false
      })
  }

  // 发表评论：成功后追加到列表尾部（服务端时间正序）+ 同步动态评论数（@Trace 联动列表卡片）
  // 追加前校验当前评论列表仍属于该帖子，发表请求在途时切走不污染新帖子的列表
  publishComment(post: FeedPost, content: string): Promise<boolean> {
    if (this.commentPublishing) {
      return Promise.resolve(false)
    }
    this.commentPublishing = true
    return FeedRepository.addComment(post.id, content)
      .then((comment: FeedComment) => {
        if (this.commentPostId === post.id) {
          this.comments = this.comments.concat([comment])
        }
        post.commentCount += 1
        return true
      })
      .catch((err: Error) => {
        this.errorMsg = err.message
        return false
      })
      .finally(() => {
        this.commentPublishing = false
      })
  }

  // 首屏 / 刷新：重置到第 1 页（切换帖子时 comments 被整体覆盖，天然清理旧数据）
  // 每次调用递增代际号：切换帖子时新请求接管，旧帖子在途响应全部作废
  loadComments(postId: number): void {
    const mySeq: number = ++this.commentSeq
    this.commentPostId = postId
    this.commentLoading = true
    FeedRepository.getComments(postId, 1, FeedViewModel.PAGE_SIZE)
      .then((page: FeedCommentPage) => {
        if (mySeq !== this.commentSeq) {
          return
        }
        this.comments = page.items
        this.commentPage = page.page
        this.commentHasMore = page.hasMore
      })
      .catch((err: Error) => {
        if (mySeq === this.commentSeq) {
          this.errorMsg = err.message
        }
      })
      .finally(() => {
        if (mySeq === this.commentSeq) {
          this.commentLoading = false
        }
      })
  }

  // 删除动态：接口成功后移除本地数据（列表项 + 详情页源），供详情页作者入口调用
  deletePost(id: number): Promise<boolean> {
    return FeedRepository.deletePost(id).then(() => {
      this.posts = this.posts.filter((p: FeedPost) => p.id !== id)
      if (this.currentPost && this.currentPost.id === id) {
        this.currentPost = undefined
      }
      return true
    }).catch((err: Error) => {
      this.errorMsg = err.message
      return false
    })
  }

  /**
   * 清空内存数据（登出 / 会话过期时调用，服务端数据不动，下次登录重新拉取）
   * 不清空会导致换账号后残留上一账号缓存的时间线（DiscoverPage 只在列表为空时补加载）
   */
  clear(): void {
    this.posts = []
    this.currentPost = undefined
    this.page = 1
    this.hasMore = true
    this.loading = false
    this.loadingMore = false
    this.comments = []
    this.commentPage = 0
    this.commentHasMore = true
    this.commentLoading = false
    this.commentLoadingMore = false
    this.commentPublishing = false
    this.commentSeq = 0
    this.commentPostId = 0
    this.errorMsg = ''
  }
}