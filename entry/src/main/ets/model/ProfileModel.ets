export class ProfileModel {
  avatar?: Resource = $r('sys.symbol.person_2_fill');
  init?: string = '登录/注册'

  constructor(avatar?: Resource, init?: string) {
    this.avatar = avatar
    this.init = init
  }
}