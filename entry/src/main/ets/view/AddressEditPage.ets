import { AddressViewModel } from '../viewmodel/AddressViewModel'
import { AddressModel, RegionModel } from '../model/AddressModel'
import { AddressRepository } from '../repository/AddressRepository'
import { RefreshContainer } from '../components/RefreshContainer'

/**
 * 收货地址编辑页（新增 / 编辑共用）
 *
 * 数据源约定（仿 GoodsDetailPage.currentGoods）：
 * 列表页写入 AddressViewModel.editingAddress 后 pushPathByName('AddressEditPage')。
 * - editingAddress.id === 0：新增态，保存调 POST /shop/addresses
 * - editingAddress.id > 0：编辑态，保存调 PUT /shop/addresses/:id（全量更新）
 *
 * 省市区选择：点击「省市区」行弹出 bindSheet 半屏，三级联动（选省 → 自动加载市 → 选市 →
 * 自动加载区县 → 选区县后回填并关闭）。数据来自 7.1 行政区划只读接口。
 *
 * 保存前本地校验必填项（姓名/手机号/省市区/详细地址），失败 toast 提示不提交。
 */
@ComponentV2
export struct AddressEditPage {
  // 共享收货地址数据源（Index 全局唯一实例）
  @Param address: AddressViewModel = new AddressViewModel()
  // 全局路由栈（保存成功后返回上一页）
  @Param navStack: NavPathStack = new NavPathStack()

  // 表单输入态（@Local 而非直接写 editingAddress，避免编辑中污染共享对象，取消时列表不受影响）
  @Local name: string = ''
  @Local phone: string = ''
  @Local province: string = ''
  @Local city: string = ''
  @Local district: string = ''
  @Local detail: string = ''
  @Local isDefault: boolean = false
  // 省市区选择器状态
  @Local showRegionSheet: boolean = false
  @Local provinces: RegionModel[] = []
  @Local cities: RegionModel[] = []
  @Local areas: RegionModel[] = []
  @Local regionLoading: boolean = false
  @Local saving: boolean = false // 保存请求在途，防连点

  aboutToAppear(): void {
    // 从共享编辑源初始化表单（新增态为空模型，各字段保持默认值）
    const a = this.address.editingAddress
    this.name = a.name
    this.phone = a.phone
    this.province = a.province
    this.city = a.city
    this.district = a.district
    this.detail = a.detail
    this.isDefault = a.isDefault
  }

  // 是否新增态：编辑源 id 为 0 表示新增
  private get isCreate(): boolean {
    return this.address.editingAddress.id === 0
  }

  // 打开省市区选择器：首次加载省级列表
  private openRegionSheet(): void {
    this.showRegionSheet = true
    if (this.provinces.length === 0) {
      this.loadProvinces()
    }
  }

  private loadProvinces(): void {
    this.regionLoading = true
    AddressRepository.getProvinces().then((list: RegionModel[]) => {
      this.provinces = list
    }).catch((err: Error) => {
      this.getUIContext().getPromptAction().showToast({ message: err.message })
    }).finally(() => {
      this.regionLoading = false
    })
  }

  private loadCities(provinceCode: string): void {
    this.regionLoading = true
    AddressRepository.getCities(provinceCode).then((list: RegionModel[]) => {
      this.cities = list
    }).catch((err: Error) => {
      this.getUIContext().getPromptAction().showToast({ message: err.message })
    }).finally(() => {
      this.regionLoading = false
    })
  }

  private loadAreas(cityCode: string): void {
    this.regionLoading = true
    AddressRepository.getAreas(cityCode).then((list: RegionModel[]) => {
      this.areas = list
    }).catch((err: Error) => {
      this.getUIContext().getPromptAction().showToast({ message: err.message })
    }).finally(() => {
      this.regionLoading = false
    })
  }

  // 选中省：回填 + 加载市列表（区县清空，等待选市后再选）
  private onSelectProvince(region: RegionModel): void {
    this.province = region.name
    this.city = ''
    this.district = ''
    this.areas = []
    this.loadCities(region.code)
  }

  // 选中市：回填 + 加载区县列表
  private onSelectCity(region: RegionModel): void {
    this.city = region.name
    this.district = ''
    this.loadAreas(region.code)
  }

  // 选中区县：回填并关闭选择器
  private onSelectArea(region: RegionModel): void {
    this.district = region.name
    this.showRegionSheet = false
  }

  // 保存：本地校验必填项，通过后调新增/修改接口，成功 toast 并返回上一页
  private save(): void {
    if (this.name.trim() === '') {
      this.toast('请输入收货人姓名')
      return
    }
    if (this.phone.trim() === '') {
      this.toast('请输入手机号')
      return
    }
    if (this.province === '' || this.city === '') {
      this.toast('请选择省市区')
      return
    }
    if (this.detail.trim() === '') {
      this.toast('请输入详细地址')
      return
    }
    if (this.saving) {
      return
    }
    this.saving = true
    // 复用编辑源的 id（新增态为 0），其余字段取表单输入
    const form: AddressModel = new AddressModel(
      this.address.editingAddress.id, this.name.trim(), this.phone.trim(),
      this.province, this.city, this.district, this.detail.trim(), this.isDefault
    )
    const request: Promise<AddressModel> = this.isCreate
      ? this.address.addAddress(form, this.isDefault)
      : this.address.updateAddress(form, this.isDefault)
    request.then(() => {
      this.toast(this.isCreate ? '新增成功' : '修改成功')
      this.navStack.pop()
    }).catch((err: Error) => {
      this.toast(err.message)
    }).finally(() => {
      this.saving = false
    })
  }

  private toast(message: string): void {
    this.getUIContext().getPromptAction().showToast({ message: message })
  }

  build() {
    NavDestination() {
      Column() {
        // 上区：下拉刷新 + 表单内容
        Column() {
          RefreshContainer({ toastText: '刷新完成' }) {
            Scroll() {
              Column({ space: 10 }) {
                // 收货人
                this.InputCard('收货人', '请输入姓名', this.name, (v: string) => {
                  this.name = v
                })
                // 手机号
                this.InputCard('手机号', '请输入手机号', this.phone, (v: string) => {
                  this.phone = v
                })
                // 省市区：点击弹三级联动选择器
                this.RegionCard()
                // 详细地址
                this.InputCard('详细地址', '街道、楼牌号等', this.detail, (v: string) => {
                  this.detail = v
                })
                // 设为默认开关
                this.DefaultSwitch()
              }
              .width('100%')
              .padding({ left: 12, right: 12, top: 8, bottom: 8 })
            }
            .scrollBar(BarState.Off)
          }
        }
        .layoutWeight(1)
        .width('100%')

        // 下区：固定底部保存按钮（位于刷新区外，下拉刷新不随之移动）
        Button(this.isCreate ? '保存' : '保存修改')
          .width('90%')
          .height(44)
          .fontSize(16)
          .fontColor('#fff')
          .backgroundColor('#E84E4E')
          .margin({ bottom: 20, top: 4 })
          .enabled(!this.saving)
          .onClick(() => {
            this.save()
          })
      }
      .width('100%')
      .height('100%')
    }
    .title(this.isCreate ? '新增地址' : '编辑地址')
    .backgroundColor($r('sys.color.ohos_id_color_sub_background'))
  }

  // 文本输入行卡片：标签 + TextInput
  @Builder
  InputCard(label: string, placeholder: string, value: string, onChange: (v: string) => void) {
    Row({ space: 12 }) {
      Text(label)
        .fontSize(14)
        .fontColor($r('sys.color.ohos_id_color_text_primary'))
        .width(70)
      TextInput({ placeholder: placeholder, text: value })
        .layoutWeight(1)
        .fontSize(14)
        .onChange(onChange)
    }
    .width('100%')
    .padding({ left: 12, right: 12, top: 6, bottom: 6 })
    .backgroundColor('#fff')
    .borderRadius(10)
  }

  // 省市区选择行：展示已选省市区，点击弹出三级联动
  @Builder
  RegionCard() {
    Row({ space: 12 }) {
      Text('省市区')
        .fontSize(14)
        .fontColor($r('sys.color.ohos_id_color_text_primary'))
        .width(70)
      Text(this.regionText())
        .layoutWeight(1)
        .fontSize(14)
        .fontColor(this.regionText() === '请选择省市区' ? '#C0C4CC' : $r('sys.color.ohos_id_color_text_primary'))
        .textAlign(TextAlign.End)
      SymbolGlyph($r('sys.symbol.chevron_right'))
        .fontSize(12)
        .fontColor(['#C0C4CC'])
    }
    .width('100%')
    .height(48)
    .padding({ left: 12, right: 12 })
    .backgroundColor('#fff')
    .borderRadius(10)
    .onClick(() => {
      this.openRegionSheet()
    })
    .bindSheet($$this.showRegionSheet, this.RegionSheetBuilder(), {
      height: SheetSize.MEDIUM,
      dragBar: true,
      showClose: true,
      title: { title: '选择省市区' },
      backgroundColor: Color.White
    })
  }

  // 设为默认开关行
  @Builder
  DefaultSwitch() {
    Row({ space: 12 }) {
      Text('设为默认地址')
        .fontSize(14)
        .fontColor($r('sys.color.ohos_id_color_text_primary'))
      Blank()
      Toggle({ type: ToggleType.Switch, isOn: this.isDefault })
        .selectedColor('#E84E4E')
        .onChange((isOn: boolean) => {
          this.isDefault = isOn
        })
    }
    .width('100%')
    .height(48)
    .padding({ left: 12, right: 12 })
    .backgroundColor('#fff')
    .borderRadius(10)
  }

  // 省市区展示文案：已选则拼接，未选显示占位
  private regionText(): string {
    let text = this.province + this.city + this.district
    return text === '' ? '请选择省市区' : text
  }

  // 三级联动选择器内容：上排步骤 Tab + 当前级列表
  @Builder
  RegionSheetBuilder() {
    Column() {
      // 步骤指示：省 / 市 / 区县
      Row() {
        this.StepTab('省', this.province)
        this.StepTab('市', this.city)
        this.StepTab('区县', this.district)
      }
      .width('100%')
      .padding({ bottom: 8 })
      .border({ width: { bottom: 1 }, color: '#F1F3F5' })

      // 三级列表（纵向排列，各自独立滚动）
      Column() {
        if (this.regionLoading && this.provinces.length === 0) {
          Column() {
            Text('加载中...')
              .fontSize(13)
              .fontColor($r('sys.color.ohos_id_color_text_tertiary'))
          }
          .justifyContent(FlexAlign.Center)
          .layoutWeight(1)
          .width('100%')
        } else {
          this.LevelList(this.provinces, (r: RegionModel) => {
            this.onSelectProvince(r)
          }, this.province)
          if (this.cities.length > 0) {
            this.LevelList(this.cities, (r: RegionModel) => {
              this.onSelectCity(r)
            }, this.city)
          }
          if (this.areas.length > 0) {
            this.LevelList(this.areas, (r: RegionModel) => {
              this.onSelectArea(r)
            }, this.district)
          }
        }
      }
      .layoutWeight(1)
      .width('100%')
    }
    .width('100%')
    .height('100%')
    .padding({ left: 12, right: 12, top: 8, bottom: 12 })
  }

  // 单个步骤 Tab：显示当前级已选名称，未选显示占位
  @Builder
  StepTab(step: string, value: string) {
    Row({ space: 4 }) {
      Text(step)
        .fontSize(12)
        .fontColor($r('sys.color.ohos_id_color_text_tertiary'))
      Text(value === '' ? `选择${step}` : value)
        .fontSize(13)
        .fontColor(value === '' ? '#C0C4CC' : '#E84E4E')
        .maxLines(1)
        .textOverflow({ overflow: TextOverflow.Ellipsis })
    }
    .layoutWeight(1)
    .justifyContent(FlexAlign.Center)
  }

  // 单个行政级别列表：点选回填
  @Builder
  LevelList(list: RegionModel[], onSelect: (r: RegionModel) => void, selectedName: string) {
    Scroll() {
      Column({ space: 4 }) {
        ForEach(list, (region: RegionModel) => {
          Row() {
            Text(region.name)
              .fontSize(14)
              .fontColor(region.name === selectedName ? '#E84E4E' : $r('sys.color.ohos_id_color_text_primary'))
            Blank()
            if (region.name === selectedName) {
              Text('✓')
                .fontSize(15)
                .fontColor('#E84E4E')
            }
          }
          .width('100%')
          .height(40)
          .padding({ left: 12, right: 12 })
          .onClick(() => {
            onSelect(region)
          })
        }, (region: RegionModel) => region.code)
      }
      .width('100%')
    }
    .layoutWeight(1)
    .scrollBar(BarState.Off)
    .margin({ top: 6 })
  }
}
