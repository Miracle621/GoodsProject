import { FeedAuthor, FeedPost } from '../model/FeedModel'
import { resolveUrl } from '../common/ApiConfig'


@ComponentV2
export struct PostCard {
  @Param post: FeedPost = new FeedPost(0, new FeedAuthor(), '', 0, 0, 0, false, '')
  @Param showDelete: boolean = false // 详情页作者本人显示「删除」
  @Param onToggleLike: (post: FeedPost) => void = () => {
  } // 点赞回调
  @Param onCommentClick: () => void = () => {
  } // 点评论图标（发现页跳详情，详情页可 no-op）
  @Param onCardClick: (post: FeedPost) => void = () => {
  } // 点卡片空白区（发现页跳详情）
  @Param onDelete: () => void = () => {
  } // 删除回调（AlertDialog 由调用方弹）

  build() {

    Column() {
      // 头部：头像 + 昵称 + 时间
      Row({ space: 10 }) {
        Stack() {
          if (this.post.author.avatar !== '') {
            Image(resolveUrl(this.post.author.avatar))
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
          Text(this.post.author.nickname !== '' ? this.post.author.nickname : this.post.author.username)
            .fontSize(15)
            .fontWeight(FontWeight.Medium)
            .fontColor($r('sys.color.ohos_id_color_text_primary'))
          Text(this.formatTime(this.post.createAt))
            .fontSize(12)
            .fontColor($r('sys.color.ohos_id_color_text_tertiary'))
        }
        .alignItems(HorizontalAlign.Start)
        .layoutWeight(1) //  吧删除按钮顶到最右

        if (this.showDelete) {
          Text('删除')
            .fontSize(13)
            .fontColor($r('sys.color.ohos_id_color_text_tertiary'))
            .onClick(() => {
              this.onDelete()
            })
            .hitTestBehavior(HitTestMode.Block) //  阻止 “冒”泡
        }
      }
      .width('100%')
      .alignItems(VerticalAlign.Center)

      // 正文
      if (this.post.content !== '') {
        Text(this.post.content)
          .width('100%')
          .fontSize(15)
          .lineHeight(22)
          .margin({ top: 8 })
          .textAlign(TextAlign.Start)
      }

      // 图片：1 张整行，多张九宫格
      if (this.post.imagesUrl.length === 1) {
        Image(resolveUrl(this.post.imagesUrl[0]))
          .width('100%')
          .height(200)
          .borderRadius(8)
          .objectFit(ImageFit.Cover)
          .margin({ top: 8 })
      } else if (this.post.imagesUrl.length > 1) {
        Grid() {
          ForEach(this.post.imagesUrl, (url: string) => {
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
          SymbolGlyph(this.post.isLike ? $r('sys.symbol.heart_fill') : $r('sys.symbol.heart'))
            .fontSize(22)
            .fontColor([this.post.isLike ? Color.Red : $r('sys.color.ohos_id_color_text_tertiary')])
          Text(`${this.post.likeCount}`)
            .fontSize(13)
            .fontColor($r('sys.color.ohos_id_color_text_secondary'))
        }
        .enabled(!this.post.liking)
        .opacity(this.post.liking ? 0.5 : 1)
        .onClick(() => {
          this.onToggleLike(this.post)
        }) // 直接调用 VM，UI 靠 @Trace 自动刷新
        .hitTestBehavior(HitTestMode.Block) //阻塞事件继续向父容器传递

        Row({ space: 6 }) {
          SymbolGlyph($r('sys.symbol.message_fill'))
            .fontSize(22)
            .fontColor([$r('sys.color.ohos_id_color_text_tertiary')])
          Text(`${this.post.commentCount}`)
            .fontSize(13)
            .fontColor($r('sys.color.ohos_id_color_text_secondary'))
        }
        .onClick(() => {
          this.onCommentClick() //  评论图标也拦截 冒泡
        })
        .hitTestBehavior(HitTestMode.Block)
      }
      .width('100%')
      .margin({ top: 10 })
    }
    .width('100%')
    .padding(12)
    .backgroundColor(Color.White)
    .borderRadius(8)
    .margin({ bottom: 8 })
    .onClick(() => {
      this.onCardClick(this.post)
    })
  }

  // RFC3339 → 可读时间（2026-08-03 02:33）
  private formatTime(time: string): string {
    if (time === '') {
      return ''
    }
    return time.replace('T', ' ').substring(0, 16)
  }
}



