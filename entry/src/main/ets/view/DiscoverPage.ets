import { RefreshContainer } from '../components/RefreshContainer';
import { FeedPost } from '../model/FeedModel';
import { FeedViewModel } from '../viewmodel/FeedViewModel';
import { PostCard } from '../components/PostCard';
import { AuthViewModel } from '../viewmodel/AuthViewModel';
@ComponentV2
export struct DiscoverPage {
  @Param feed: FeedViewModel = new FeedViewModel()
  @Param navStack: NavPathStack = new NavPathStack()
  @Param auth: AuthViewModel = new AuthViewModel()

  build() {
    NavDestination() {
      Stack({ alignContent: Alignment.BottomEnd }) {
        RefreshContainer({
          toastText: '刷新完成',
          bgc: $r('sys.color.color_sidebarcontainer_sub_bg'),
          onRefresh: () => {
            this.feed.loadFirstPage()
          }
        }) {
          if (this.feed.loading && this.feed.posts.length === 0) {
            // 首屏加载中
            Column({ space: 10 }) {
              LoadingProgress()
                .width(40)
                .height(40)
                .color(Color.Gray)
              Text('加载中...')
                .fontSize(13)
                .fontColor($r('sys.color.ohos_id_color_text_tertiary'))
            }
            .width('100%')
            .height('100%')
            .justifyContent(FlexAlign.Center)
          } else if (this.feed.posts.length === 0) {
            // 空态：仍可下拉刷新
            Column({ space: 8 }) {
              Text('还没有动态，下拉刷新试试')
                .fontSize(14)
                .fontColor($r('sys.color.ohos_id_color_text_tertiary'))
            }
            .width('100%')
            .height('100%')
            .justifyContent(FlexAlign.Center)
          } else {
            List() {
              Repeat<FeedPost>(this.feed.posts)
                .each((row: RepeatItem<FeedPost>) => {
                  ListItem() {
                    PostCard({
                      post: row.item,
                      onToggleLike: (p: FeedPost) => {
                        this.feed.toggleLike(p)
                      },
                      onCommentClick: () => {
                        this.openDetail(row.item)
                      },
                      onCardClick: () => {
                        this.openDetail(row.item)
                      }
                    })
                  }
                })
                .key((post: FeedPost) => post.id.toString())
                .virtualScroll()
            }
            .onReachEnd(() => {
              this.feed.loadMore()
            }) // 上滑 → 加载更多
            .scrollBar(BarState.Off)
          }
        }

        Column() {
          SymbolGlyph($r('sys.symbol.plus'))
            .fontSize(26)
            .fontColor([Color.White])
            .height('100%')
        }
        .width(56)
        .height(56)
        .borderRadius(28)
        .backgroundColor('#007AFF')
        .shadow({ radius: 10, color: '#33000000', offsetY: 3 })
        .margin({ right: 16, bottom: 20 })
        .onClick(() => {
          this.openPublish()
        })
      }
    }
  }

  // feed.errorMsg 变化即 toast；currentPost 守卫防止详情页在栈顶时重复弹窗
  @Monitor('feed.errorMsg')
  onFeedError(): void {
    if (this.feed.errorMsg !== '' && this.feed.currentPost === undefined) {
      this.getUIContext().getPromptAction().showToast({ message: this.feed.errorMsg })
      this.feed.errorMsg = '' // 复位
    }
  }

  // 登录成功且时间线仍为空（未登录冷启动时加载失败）→ 自动补加载
  @Monitor('auth.isLogin')
  onLoginChanged(): void {
    if (this.auth.isLogin && this.feed.posts.length === 0) {
      this.feed.loadFirstPage()
    }
  }

  private openDetail(post: FeedPost): void {
    this.feed.currentPost = post // 同一实例 → 详情页点赞/评论数 @Trace 回流列表
    this.navStack.pushPathByName('PostDetailPage', null)
  }

  private openPublish(): void {
    if (!this.auth.isLogin) {
      this.getUIContext().getPromptAction().showToast({ message: '请先登录' })
      this.navStack.pushPathByName('LoginPage', null)
      return
    }
    this.navStack.pushPathByName('PublishPage', null)

  }
}
