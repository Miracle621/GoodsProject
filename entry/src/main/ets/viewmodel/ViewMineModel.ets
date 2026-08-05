import { ProfileModel } from '../model/ProfileModel'
import { AboutModel, MineListModel, SettingListModel } from '../model/MineModel'
import { AuthViewModel } from './AuthViewModel'

@ObservedV2
export class ViewMineModel {
  @Trace profile: ProfileModel = new ProfileModel($r('sys.symbol.person_2_fill'), '登录/注册')
  @Trace list: MineListModel[] = []
  @Trace setting_list: SettingListModel[] = []
  @Trace about: AboutModel = new AboutModel('XX 商城', "1.1.1")

  constructor() {
    this.initData()
  }

  private initData() {

    this.list = [
      new MineListModel('1', $r('sys.symbol.arrow_counterclockwise_clock'), '历史浏览'),
      new MineListModel('2', $r('sys.symbol.list_square_bill'), '查看订单'),
      new MineListModel('3', $r('sys.symbol.map_badge_local'), '收货地址'),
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