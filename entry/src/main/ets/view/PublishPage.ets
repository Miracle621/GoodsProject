import { FeedViewModel } from '../viewmodel/FeedViewModel'
import { PublishViewModel } from '../viewmodel/PublishViewModel'

@ComponentV2
export struct PublishPage {
  @Param pvm: PublishViewModel = new PublishViewModel()
  @Param feed: FeedViewModel = new FeedViewModel()
  @Param navStack: NavPathStack = new NavPathStack()

  build() {
    NavDestination() {
      Column() {
        Scroll() {
          Column() {
            TextArea({
              placeholder: '分享新鲜事...',
              text: this.pvm.content
            })
              .onChange((val:string) => {
                this.pvm.content = val
              })
              .maxLength(500)
              .height(150)
              .backgroundColor('#f5f5f5')
              .borderRadius(8)
              .padding(10)
            Text(`${this.pvm.content.length} / 500`)
              .alignSelf(ItemAlign.End)
              .fontSize(12)
              .fontColor($r('sys.color.ohos_id_color_text_tertiary'))

            Grid() {
              ForEach(this.pvm.selectedImages, (uri: string, index: number) => {
                GridItem() {
                  Stack() {
                    Image(uri)
                      .width('100%').height('100%').borderRadius(6).objectFit(ImageFit.Cover) // 本地 uri 直接显示
                    Text('×')                           // 右上角删除角标
                      .width(20)
                      .height(20)
                      .borderRadius(10)
                      .backgroundColor('#99000000')
                      .fontColor(Color.White)
                      .textAlign(TextAlign.Center)
                      .align(Alignment.TopEnd)
                      .onClick(() => {
                        this.pvm.removeImage(index)
                      })
                  }
                  .width('100%')
                  .aspectRatio(1)
                }
              }, (uri: string) => uri) //  uri 唯一

              if (this.pvm.selectedImages.length < 9) {
                GridItem() {
                  Column() {
                    SymbolGlyph($r('sys.symbol.plus')).fontSize(28).fontColor([Color.Gray])
                  }
                  .width('100%')
                  .aspectRatio(1)
                  .justifyContent(FlexAlign.Center)
                  .backgroundColor('#F5F5F5')
                  .borderRadius(6)
                  .border({ width: 1, color: '#E0E0E0', style: BorderStyle.Dashed })
                  .onClick(() => {
                    if (this.pvm.selectedImages.length >= 9) {
                      this.getUIContext().getPromptAction().showToast({ message: '最多选择 9 张图片' })
                      return
                    }
                    this.pvm.pickImages()
                  })
                }
              }
            }
            .columnsTemplate('1fr 1fr 1fr')
            .rowsGap(6)
            .columnsGap(6)
            .width('100%')

          }
        }
      }
      .layoutWeight(1)

      Row() {
        Button(this.pvm.publishing ? '发布中...' : '发布')
          .width('90%')
          .height(44)
          .borderRadius(22)
          .fontColor(Color.White)
          .enabled(!this.pvm.publishing && this.pvm.content.trim().length > 0)  // 空内容禁用 + 防连点
          .onClick(() => {
            this.doPublish()
          })
          .margin({ bottom: 16 })
      }
    }.title('发布动态')
  }

  private doPublish(): void {
    this.pvm.publish()
      .then(() => {
        this.getUIContext().getPromptAction().showToast({ message: '发布成功' })
        this.feed.loadFirstPage() // 刷新时间线，新动态置顶
        this.navStack.pop() // 返回发现页
      })
      .catch((err: Error) => {
        this.getUIContext().getPromptAction().showToast({ message: err.message })
      })
  }
}