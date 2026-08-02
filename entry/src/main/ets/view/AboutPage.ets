import { AboutModel } from '../model/MineModel';
import { ViewMineModel } from '../viewmodel/ViewMineModel';

@ComponentV2
export struct AboutPage {
  @Param about: ViewMineModel = new ViewMineModel()

  build() {
    NavDestination() {
      Column({ space: 7 }) {
        ForEach(this.about.about, (i: AboutModel) => {
          this.Item(i)
        })
      }
      .width('100%')
      .justifyContent(FlexAlign.Center)
      .height('30%')
    }
    .title('关于')
    .backgroundColor($r('sys.color.ohos_id_color_sub_background'))

  }

  @Builder
  Item(i: AboutModel) {
    Image(i.icon)
      .width(64)
      .borderRadius(20)
    Text(i.text)
      .fontSize(18)
      .fontWeight(700)
    Text(`版本号:\t\t${i.version_N}`)
  }
}