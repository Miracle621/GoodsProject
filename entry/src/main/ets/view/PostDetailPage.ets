import { resolveUrl } from '../common/ApiConfig'
import { PostCard } from '../components/PostCard'
import { FeedComment, FeedPost } from '../model/FeedModel'
import { AuthViewModel } from '../viewmodel/AuthViewModel'
import { FeedViewModel } from '../viewmodel/FeedViewModel'

@ComponentV2
export struct PostDetailPage {
  @Param feed: FeedViewModel = new FeedViewModel() // 数据源：currentPost / comments / 点赞 / 删除
  @Param auth: AuthViewModel = new AuthViewModel() // 判断"作者本人"（删除入口）
  @Param navStack: NavPathStack = new NavPathStack()
  @Local commentText: string = '' // 评论输入框（页面级临时状态，不进 VM）

  aboutToAppear(): void {
    const post = this.feed.currentPost
    if (post) {
      this.feed.loadComments(post.id)
    }
  }

  @Builder
  commentRow(c: FeedComment) {
    Row({ space: 8 }) {
      Stack() {
        if (c.author.avatar !== '') {
          Image(resolveUrl(c.author.avatar))
            .width(32)
            .height(32)
            .borderRadius(16)
            .objectFit(ImageFit.Cover)
        } else {
          SymbolGlyph($r('sys.symbol.person_2_fill'))
            .fontSize(20)
            .fontColor([Color.White])
        }
      }
      .width(32)
      .height(32)
      .borderRadius(16)
      .backgroundColor('#E8E8E8')
      .clip(true)

      Column({ space: 2 }) {
        Row({ space: 6 }) {
          Text(c.author.nickname !== '' ? c.author.nickname : c.author.username)
            .fontSize(13)
            .fontWeight(FontWeight.Medium)
          Text(this.formatTime(c.createdAt))
            .fontSize(11)
            .fontColor($r('sys.color.ohos_id_color_text_tertiary'))
        }
        Text(c.content)
          .fontSize(15)
          .lineHeight(20)
      }
      .layoutWeight(1)
      .alignItems(HorizontalAlign.Start)
    }
    .width('100%')
    .padding({
      left: 12,
      right: 12,
      top: 8,
      bottom: 8
    })
  }

  build() {
    NavDestination() {
      if (this.feed.currentPost === undefined) {
        // 防御空态
        Column() {
          Text('动态不存在')
            .alignSelf(ItemAlign.Center)
            .fontColor($r('sys.color.ohos_id_color_text_tertiary'))
        }
        .width('100%')
        .height('100%')
        .alignItems(HorizontalAlign.Center)
        .justifyContent(FlexAlign.Center)
      } else {
        Column() {
          List() {
            ListItem() {
              PostCard({
                post: this.feed.currentPost,
                onToggleLike: (p: FeedPost) => this.feed.toggleLike(p),
                showDelete: this.isOwner(),
                onDelete: () => {
                  this.confirmDelete()
                }
              })
            }

            //  评论标题
            ListItem() {
              Row() {
                Text(`评论 ${this.feed.currentPost.commentCount}`)
                  .fontSize(13)
                  .fontWeight(FontWeight.Medium)
                  .fontColor($r('sys.color.ohos_id_color_text_secondary'))
              }
              .width('100%')
              .padding({ left: 12, top: 4, bottom: 4 })
            }

            if (this.feed.comments.length === 0) {
              ListItem() {
                Text('还没有评论，来抢沙发')
                  .alignSelf(ItemAlign.Center)
                  .fontColor($r('sys.color.ohos_id_color_text_tertiary'))
              } // 空态
            } else {
              ForEach(this.feed.comments, (c: FeedComment) => {
                this.commentRow(c)
              }, (c: FeedComment) => c.id.toString())
            }
          }
          .layoutWeight(1)
          .scrollBar(BarState.Off)
          .onReachEnd(() => {
            const post = this.feed.currentPost
            if (post) {
              this.feed.loadMoreComments(post.id)
            }
          })

          //  底部固定输入栏
          Row({ space: 8 }) {
            TextInput({
              placeholder: '说点什么...',
              text: this.commentText
            })
              .onChange((v: string) => {
                this.commentText = v
              })
              .layoutWeight(1)
              .height(36)
              .borderRadius(18)
              .backgroundColor('#F5F5F5')

            Button('发送')
              .height(36)
              .fontSize(14)
              .enabled(!this.feed.commentPublishing && this.commentText.trim().length > 0)
              .onClick(() => {
                this.sendComment()
              })
          }
          .width('100%')
          .padding({ left: 12, right: 12, top: 8, bottom: 12 })
          .backgroundColor(Color.White)
        }
        .width('100%')
        .height('100%')
      }
    }
    .title('动态详情')
  }

  // RFC3339 → 可读时间（2026-08-03 02:33）
  private formatTime(time: string): string {
    if (time === '') {
      return ''
    }
    return time.replace('T', ' ').substring(0, 16)
  }

  //  删除动态
  private confirmDelete(): void {
    this.getUIContext().showAlertDialog({
      title: '删除动态',
      message: '删除后不可恢复，确定删除吗？',
      primaryButton: {
        value: '取消', action: () => {
        }
      },
      secondaryButton: {
        value: '确定',
        fontColor: Color.Red,
        action: () => {
          const id = this.feed.currentPost?.id
          if (id === undefined) {
            return
          }
          this.feed.deletePost(id).then((ok: boolean) => {
            if (ok) {
              this.getUIContext().getPromptAction().showToast({ message: '已删除' })
              this.navStack.pop() // deletePost 已清 currentPost + 列表项
            } else {
              this.getUIContext().getPromptAction().showToast({ message: this.feed.errorMsg || '删除失败' })
            }
          })
        }
      }
    })
  }

  //  发布评论
  private sendComment(): void {
    const post = this.feed.currentPost
    if (!post) {
      return
    }
    this.feed.publishComment(post, this.commentText.trim()).then((ok: boolean) => {
      if (ok) {
        this.commentText = ''
      } else {
        this.getUIContext().getPromptAction().showToast({ message: this.feed.errorMsg || '评论失败' })
      }
    })
  }

  //  作者归属
  private isOwner(): boolean {
    const me = this.auth.currentUser
    const post = this.feed.currentPost
    return me !== undefined && post !== undefined && me.id === post.author.id
  }
}