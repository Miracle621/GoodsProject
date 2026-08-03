/**
 * 用户数据模型
 *
 * 描述一个模拟登录用户的基本信息，
 * 密码为模拟场景下的明文存储，仅用于演示。
 */
export class AuthModel {
  id: string               // 用户唯一标识
  username: string         // 登录账号
  password: string         // 登录密码（模拟场景明文存储）
  nickname: string         // 展示昵称
  avatar: Resource         // 头像图标

  /**
   * 构造方法
   *
   * @param id       用户唯一标识
   * @param username 登录账号
   * @param password 登录密码
   * @param nickname 展示昵称
   * @param avatar   头像图标，默认使用系统人物图标
   */
  constructor(
    id: string,
    username: string,
    password: string,
    nickname: string,
    avatar: Resource = $r('sys.symbol.person_2_fill')
  ) {
    this.id = id
    this.username = username
    this.password = password
    this.nickname = nickname
    this.avatar = avatar
  }
}
