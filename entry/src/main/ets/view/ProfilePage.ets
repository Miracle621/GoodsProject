import { ViewMineModel } from '../viewmodel/ViewMineModel';
import { MineListModel } from '../model/MineModel';
import { isRefresh } from '../components/isRefresh';

@ComponentV2
export struct ProfilePage {
  @Param viewmodel: ViewMineModel = new ViewMineModel
  @Param navStack: NavPathStack = new NavPathStack()

  build() {
    isRefresh() {
      Scroll() {
        Column({ space: 10 }) {
          this.ProfilePage()
          List() {
            ForEach(this.viewmodel.list.slice(0, 4), (i: MineListModel) => {
              this.ListItemRow(i)
            })
          }
          .divider({
            strokeWidth: 0.5,
            color: '#cfcfcf',
            startMargin: 48,
            endMargin: 5
          })
          .backgroundColor('#fff')
          .borderRadius(15)

          if (this.viewmodel.list.length > 4) {
            List() {
              ForEach(this.viewmodel.list.slice(4, 5), (i: MineListModel) => {
                this.ListItemRow(i)
              })
            }
            .backgroundColor('#fff')
            .borderRadius(15)
          }
        }
        .width('90%')
        .height('100%')
      }
    }
  }

  @Builder
  ProfilePage() {
    Flex(
      {
        direction: FlexDirection.Row,
        alignItems: ItemAlign.Center,
        space: { main: { value: 14, unit: 1 } }
      }
    ) {
      Row() {
        SymbolGlyph(this.viewmodel.profile.avatar)
          .fontSize(28)
          .fontColor(['#fff'])
      }
      .alignItems(VerticalAlign.Center)
      .justifyContent(FlexAlign.Center)
      .backgroundColor('#ccc')
      .borderRadius('45%')
      .width(48)
      .height(48)

      Text(this.viewmodel.profile.user)
        .fontSize(18)
        .flexGrow(1) //  分配父组件的剩余空间
    }
    .height(80)
    .borderRadius(14)
    .backgroundColor('#fff')
    .padding({ left: 10 })
    .onClick(() => {
      this.navStack.pushPath({ name: 'LoginPage' })
    })

  }

  @Builder
  ListItemRow(i: MineListModel) {
    ListItem() {
      Row({ space: 10 }) {
        SymbolGlyph(i.icon)
          .fontSize(28)
        Text(i.text)
          .fontSize(14)
        Blank()
        SymbolGlyph($r('sys.symbol.chevron_right')).margin({ right: 20 })
      }
      .padding({ left: 10 })
      .width('100%')
      .height(60)
      .onClick(() => {
        if (i.routerPath) {
          this.navStack.pushPath({name:i.routerPath})
        }
      })

    }
  }
}