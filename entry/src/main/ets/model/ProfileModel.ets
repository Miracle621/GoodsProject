export class ProfileModel {
  avatar?: Resource = $r('sys.symbol.person_2_fill');
  user?: string = '登录/注册'

  constructor(avatar?: Resource, user?: string) {
    this.avatar = avatar
    this.user = user
  }
}