import { FeedPage, FeedPost } from '../model/FeedModel';
import { FeedRepository } from '../repository/FeedRepository';

@ObservedV2
export class FeedViewModel {
  private static readonly PAGE_SIZE: number = 10 //  后端默认分页大小
  @Trace posts: FeedPost[] = []
  @Trace page: number = 1 // 当前已加载页码
  @Trace hasMore: boolean = true //  是否还有下一页
  @Trace loading: boolean = false //  首屏/下拉刷新中（用于防重入 + 显示 loading）
  @Trace loadingMore: boolean = false //  上滑加载更多中
  @Trace errorMsg: string = '' //  最近一次错误信息（View 用它 toast，仿 AuthViewModel.errorMsg）
  constructor() {
    this.loadFirstPage()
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
  toggleLike(post: FeedPost): void {
    const prevLike = post.isLike
    const prevCount = post.likeCount
    post.isLike = !prevLike // 立即切换 UI
    post.likeCount = prevLike ? prevCount - 1 : prevCount + 1
    FeedRepository.toggleLike(post.id)
      .then((liked: boolean) => {
        post.isLike = liked // 以服务端返回为准
        post.likeCount = liked ? prevCount + 1 : prevCount
      })
      .catch((err: Error) => {
        post.isLike = prevLike // 失败回滚
        post.likeCount = prevCount
        this.errorMsg = err.message
      })
  }
}