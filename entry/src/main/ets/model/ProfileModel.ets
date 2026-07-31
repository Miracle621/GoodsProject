@ObservedV2
export class ProfileModel {
  @Trace avatar?: Resource = $r('sys.symbol.person_2_fill');
  @Trace name?: string = '登录/注册'

  constructor(avatar?: Resource, name?: string) {
    this.avatar = avatar
    this.name = name
  }
}