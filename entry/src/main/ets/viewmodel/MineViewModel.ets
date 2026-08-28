import { ProfileModel } from '../model/ProfileModel'
import { AboutModel, MineListModel, SettingListModel } from '../model/MineModel'

/**
 * “我的”页视图模型
 *
 * 集中管理个人中心页（头像信息、功能列表、设置列表、关于信息）的展示数据。
 */
@ObservedV2
export class MineViewModel {
  @Trace profile: ProfileModel = new ProfileModel($r('sys.symbol.person_2_fill'), '登录/注册')
  @Trace list: MineListModel[] = []
  @Trace setting_list: SettingListModel[] = []
  @Trace about: AboutModel = new AboutModel('XX 商城', "1.1.1")

  constructor() {
    this.initData()
  }

  private initData() {

    this.list = [
      new MineListModel('1', $r('sys.symbol.arrow_counterclockwise_clock'), '历史浏览', 'HistoryPage'),
      new MineListModel('2', $r('sys.symbol.list_square_bill'), '查看订单', 'OrderListPage'),
      new MineListModel('3', $r('sys.symbol.map_badge_local'), '收货地址', 'AddressListPage'),
      new MineListModel('4', $r('sys.symbol.service'), '在线客服'),
      new MineListModel('5', $r('sys.symbol.gearshape'), '设置', 'SettingPage'),
    ]

    this.setting_list = [
      new SettingListModel('1', '消息通知'),
      new SettingListModel('2', '显示'),
      new SettingListModel('3', '隐私'),
      new SettingListModel('4', '关于', 'AboutPage'),
    ]
  }
}
