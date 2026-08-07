@ComponentV2
export struct RefreshContainer {
  @BuilderParam content: () => void
  @Param onRefresh: () => void = () => {
  }
  @Param toastText: string = ''
  @Param refreshTime: number = 1000
  @Param bgc: ResourceColor = Color.Transparent
  @Local isRefreshing: boolean = false

  build() {
    Refresh({ refreshing: this.isRefreshing }) {
      this.content()
    }
    .backgroundColor(this.bgc)
    .onRefreshing(() => {
      this.isRefreshing = true
      this.onRefresh()
      setTimeout(() => {
        this.isRefreshing = false
        if (this.toastText !== '') {
          this.getUIContext().getPromptAction().showToast({ message: this.toastText })
        }
      }, this.refreshTime)
    })
    .width('100%')
    .height('100%')
  }
}
