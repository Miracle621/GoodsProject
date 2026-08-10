import { RefreshContainer } from '../components/RefreshContainer';
import { FeedPost } from '../model/FeedModel';
import { FeedViewModel } from '../viewmodel/FeedViewModel';
import { resolveUrl } from '../common/ApiConfig';

@ComponentV2
export struct DiscoverPage {
  @Param feed: FeedViewModel = new FeedViewModel()
  @Param navStack: NavPathStack = new NavPathStack()

  build() {
    NavDestination() {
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
            ForEach(this.feed.posts, (post: FeedPost) => {
              ListItem() {
                this.postCard(post)
              }
            }, (post: FeedPost) => post.id.toString()) // 稳定 key
          }
          .onReachEnd(() => {
            this.feed.loadMore()
          }) // 上滑 → 加载更多
          .scrollBar(BarState.Off)
        }
      }
    }
  }

  @Builder
  postCard(post: FeedPost) {
    Column() {
      // 头部：头像 + 昵称 + 时间
      Row({ space: 10 }) {
        Stack() {
          if (post.author.avatar !== '') {
            Image(resolveUrl(post.author.avatar))
              .width(40)
              .height(40)
              .borderRadius(20)
              .objectFit(ImageFit.Cover)
          } else {
            SymbolGlyph($r('sys.symbol.person_2_fill'))
              .fontSize(24)
              .fontColor([Color.White])
          }
        }
        .width(40)
        .height(40)
        .borderRadius(20)
        .backgroundColor('#E8E8E8')
        .clip(true)

        Column({ space: 2 }) {
          Text(post.author.nickname !== '' ? post.author.nickname : post.author.username)
            .fontSize(15)
            .fontWeight(FontWeight.Medium)
            .fontColor($r('sys.color.ohos_id_color_text_primary'))
          Text(this.formatTime(post.createAt))
            .fontSize(12)
            .fontColor($r('sys.color.ohos_id_color_text_tertiary'))
        }
        .alignItems(HorizontalAlign.Start)
      }
      .width('100%')
      .alignItems(VerticalAlign.Center)

      // 正文
      if (post.content !== '') {
        Text(post.content)
          .width('100%')
          .fontSize(15)
          .lineHeight(22)
          .margin({ top: 8 })
          .textAlign(TextAlign.Start)
      }

      // 图片：1 张整行，多张九宫格
      if (post.imagesUrl.length === 1) {
        Image(resolveUrl(post.imagesUrl[0]))
          .width('100%')
          .height(200)
          .borderRadius(8)
          .objectFit(ImageFit.Cover)
          .margin({ top: 8 })
      } else if (post.imagesUrl.length > 1) {
        Grid() {
          ForEach(post.imagesUrl, (url: string) => {
            GridItem() {
              Image(resolveUrl(url))
                .width('100%')
                .height('100%')
                .borderRadius(6)
                .objectFit(ImageFit.Cover)
            }
          })
        }
        .columnsTemplate('1fr 1fr 1fr')
        .rowsGap(6)
        .columnsGap(6)
        .aspectRatio(1)
        .width('100%')
        .margin({ top: 8 })
      }

      // 底部操作栏：点赞 + 评论数
      Row({ space: 20 }) {
        Row({ space: 6 }) {
          SymbolGlyph(post.isLike ? $r('sys.symbol.heart_fill') : $r('sys.symbol.heart'))
            .fontSize(22)
            .fontColor([post.isLike ? Color.Red : $r('sys.color.ohos_id_color_text_tertiary')])
          Text(`${post.likeCount}`)
            .fontSize(13)
            .fontColor($r('sys.color.ohos_id_color_text_secondary'))
        }
        .enabled(!post.liking)
        .opacity(post.liking ? 0.5 : 1)
        .onClick(() => {
          this.feed.toggleLike(post)
        }) // 直接调用 VM，UI 靠 @Trace 自动刷新

        Row({ space: 6 }) {
          SymbolGlyph($r('sys.symbol.message_fill'))
            .fontSize(22)
            .fontColor([$r('sys.color.ohos_id_color_text_tertiary')])
          Text(`${post.commentCount}`)
            .fontSize(13)
            .fontColor($r('sys.color.ohos_id_color_text_secondary'))
        }
      }
      .width('100%')
      .margin({ top: 10 })
    }
    .width('100%')
    .padding(12)
    .backgroundColor(Color.White)
    .borderRadius(8)
    .margin({ bottom: 8 })
  }

  // RFC3339 → 可读时间（2026-08-03 02:33）
  private formatTime(time: string): string {
    if (time === '') {
      return ''
    }
    return time.replace('T', ' ').substring(0, 16)
  }
}
