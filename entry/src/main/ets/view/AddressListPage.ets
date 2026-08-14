import { AddressViewModel } from '../viewmodel/AddressViewModel'
import { AddressModel } from '../model/AddressModel'
import { RefreshContainer } from '../components/RefreshContainer'

/**
 * 收货地址列表页（「我的」→ 收货地址）
 *
 * - 空地址：居中占位 + 「新增地址」按钮
 * - 地址卡片：收货人 + 手机号 + 省市区/详细地址 + 默认标识 + 操作（设为默认/编辑/删除）
 * - 底部固定「新增地址」按钮，跳转 AddressEditPage（新增态）
 * - 卡片右上「编辑」/左侧操作：先写入 AddressViewModel.editingAddress 再跳编辑页（编辑态）
 *
 * 所有增删改直接调用 AddressViewModel 的业务方法，@Trace 驱动界面实时刷新。
 */
@ComponentV2
export struct AddressListPage {
  // 共享收货地址数据源（Index 全局唯一实例，与结算页/编辑页共享）
  @Param address: AddressViewModel = new AddressViewModel()
  // 全局路由栈
  @Param navStack: NavPathStack = new NavPathStack()

  aboutToAppear(): void {
    // 每次进入页面都刷新，保证与结算页/其他入口改动同步
    this.address.loadAddresses()
  }

  // 进入新增地址页：先重置编辑源为空模型，再跳转（编辑页据此识别为新增态）
  private goCreate(): void {
    this.address.editingAddress = new AddressModel()
    this.navStack.pushPathByName('AddressEditPage', null)
  }

  // 进入编辑地址页：把目标地址写入共享编辑源再跳转（编辑页据此识别为编辑态）
  private goEdit(item: AddressModel): void {
    // 复制一份避免编辑中直接改动列表原对象（取消时列表不受影响）
    this.address.editingAddress = new AddressModel(
      item.id, item.name, item.phone, item.province, item.city,
      item.district, item.detail, item.isDefault, item.createdAt
    )
    this.navStack.pushPathByName('AddressEditPage', null)
  }

  build() {
    NavDestination() {
      Column() {
        // 上区：下拉刷新 + 地址列表
        Column() {
          RefreshContainer({
            toastText: '刷新完成',
            onRefresh: () => {
              this.address.loadAddresses()
            }
          }) {
            if (this.address.items.length === 0) {
              this.EmptyView()
            } else {
              // 地址列表
              List({ space: 10 }) {
                ForEach(this.address.items, (item: AddressModel) => {
                  ListItem() {
                    this.AddressCard(item)
                  }
                }, (item: AddressModel) => item.id.toString())
              }
              .layoutWeight(1)
              .width('100%')
              .scrollBar(BarState.Off)
              .padding({ left: 12, right: 12, top: 8, bottom: 8 })
            }
          }
        }
        .layoutWeight(1)
        .width('100%')

        // 下区：固定底部新增按钮（位于刷新区外，下拉刷新不随之移动）
        Button('新增地址')
          .width('90%')
          .height(44)
          .fontSize(16)
          .fontColor('#fff')
          .backgroundColor('#E84E4E')
          .margin({ bottom: 20, top: 4 })
          .onClick(() => {
            this.goCreate()
          })
      }
      .width('100%')
      .height('100%')
    }
    .title('收货地址')
    .backgroundColor($r('sys.color.ohos_id_color_sub_background'))
  }

  // 空地址占位：图标 + 文案
  @Builder
  EmptyView() {
    Column({ space: 14 }) {
      SymbolGlyph($r('sys.symbol.map_badge_local'))
        .fontSize(64)
        .fontColor(['#D5D9E0'])
      Text('还没有收货地址，点击下方按钮添加吧')
        .fontSize(14)
        .fontColor($r('sys.color.ohos_id_color_text_tertiary'))
    }
    .justifyContent(FlexAlign.Center)
    .layoutWeight(1)
    .width('100%')
  }

  // 单个地址卡片：收货人/手机号 + 默认标识 + 省市区详细地址 + 操作行
  @Builder
  AddressCard(item: AddressModel) {
    Column() {
      // 收货人 + 手机号 + 默认标识
      Row({ space: 8 }) {
        Text(item.name)
          .fontSize(16)
          .fontWeight(600)
          .fontColor($r('sys.color.ohos_id_color_text_primary'))
        Text(item.phone)
          .fontSize(13)
          .fontColor($r('sys.color.ohos_id_color_text_secondary'))
        if (item.isDefault) {
          Text('默认')
            .fontSize(10)
            .fontColor('#E84E4E')
            .backgroundColor('#FDEBEB')
            .borderRadius(4)
            .padding({ left: 5, right: 5, top: 1, bottom: 1 })
        }
        Blank()
        // 编辑入口
        Text('编辑')
          .fontSize(13)
          .fontColor('#4A90D9')
          .onClick(() => {
            this.goEdit(item)
          })
      }
      .width('100%')

      // 省市区 + 详细地址
      Text(item.fullAddress)
        .fontSize(13)
        .fontColor($r('sys.color.ohos_id_color_text_secondary'))
        .maxLines(2)
        .textOverflow({ overflow: TextOverflow.Ellipsis })
        .width('100%')
        .margin({ top: 8 })

      // 操作行：非默认地址显示「设为默认」，默认地址显示「删除」
      if (!item.isDefault) {
        Row({ space: 20 }) {
          Text('设为默认')
            .fontSize(13)
            .fontColor('#4A90D9')
            .enabled(!item.pending)
            .onClick(() => {
              this.address.setDefault(item.id)
            })
          Text('删除')
            .fontSize(13)
            .fontColor('#E84E4E')
            .enabled(!item.pending)
            .onClick(() => {
              this.confirmDelete(item)
            })
        }
        .width('100%')
        .justifyContent(FlexAlign.End)
        .margin({ top: 10 })
        .padding({ top: 10 })
        .border({ width: { top: 1 }, color: '#F1F3F5' })
      } else {
        // 默认地址：删除后暂无默认地址，二次确认后物理删除
        Row({ space: 20 }) {
          Blank()
          Text('删除')
            .fontSize(13)
            .fontColor('#E84E4E')
            .enabled(!item.pending)
            .onClick(() => {
              this.confirmDelete(item)
            })
        }
        .width('100%')
        .margin({ top: 10 })
        .padding({ top: 10 })
        .border({ width: { top: 1 }, color: '#F1F3F5' })
      }
    }
    .width('100%')
    .padding(14)
    .backgroundColor('#fff')
    .borderRadius(10)
  }

  // 删除前二次确认：确认后调服务端删除并移除本地
  private confirmDelete(item: AddressModel): void {
    this.getUIContext().showAlertDialog({
      message: '确定要删除该收货地址吗？',
      title: '删除地址',
      primaryButton: {
        value: '取消',
        action: () => {
        }
      },
      secondaryButton: {
        value: '删除',
        fontColor: Color.Red,
        action: () => {
          this.address.removeAddress(item.id).catch((err: Error) => {
            this.getUIContext().getPromptAction().showToast({ message: err.message })
          })
        }
      }
    })
  }
}
