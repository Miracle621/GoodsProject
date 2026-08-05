/**
 * 用户数据模型
 *
 * 描述一个模拟登录用户的基本信息，
 * 密码为模拟场景下的明文存储，仅用于演示。
 */
export class AuthModel {
  id: number // 用户唯一标识
  username: string // 登录账号
  nickname: string // 展示昵称
  avatarUrl: string // 头像图标

  /**
   * 构造方法
   *
   * @param id       用户唯一标识
   * @param username 登录账号
   * @param password 登录密码
   * @param nickname 展示昵称
   * @param avatar   头像图标，默认使用系统人物图标
   */
  // 登录态（不入库，仅客户端持有）
  accessToken: string = ''

  constructor(
    id: number = 0,
    username: string = '',
    nickname: string = '',
    avatarUrl: string = ''
  ) {
    this.id = id
    this.username = username
    this.nickname = nickname
    this.avatarUrl = avatarUrl
  }
}
