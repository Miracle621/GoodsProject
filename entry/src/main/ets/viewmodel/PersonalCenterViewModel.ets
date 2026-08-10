import { AuthViewModel } from './AuthViewModel'
import { photoAccessHelper } from '@kit.MediaLibraryKit'
import { fileIo } from '@kit.CoreFileKit'

/**
 * 个人中心视图模型
 *
 * 负责头像更换的完整流程：拉起图库选图 → 读取文件数据 → 调用 AuthViewModel 上传。
 * 上传结果由 AuthViewModel 的 currentUser/errorMsg 驱动界面刷新。
 */
@ObservedV2
export class PersonalCenterViewModel {
  @Trace uploading: boolean = false

  // @Trace auth: AuthViewModel = new AuthViewModel()

  /**
   * 选图并上传头像
   *
   * @param auth 登录/用户视图模型（提供头像上传接口）
   * @returns true 表示上传成功；false 表示用户取消选择
   */
  async pickAndUploadAvatar(auth: AuthViewModel): Promise<boolean> {
    if (this.uploading) {
      return false
    }
    this.uploading = true
    try {
      const options = new photoAccessHelper.PhotoSelectOptions()
      options.MIMEType = photoAccessHelper.PhotoViewMIMETypes.IMAGE_TYPE
      options.maxSelectNumber = 1
      const picker = new photoAccessHelper.PhotoViewPicker()
      const res: photoAccessHelper.PhotoSelectResult = await picker.select(options)
      if (!res || res.photoUris.length === 0) {
        return false
      }
      const uri = res.photoUris[0]
      const data = this.readImagedata(uri)
      const fileName = uri.substring(uri.lastIndexOf('/') + 1)
      return await auth.uploadAvatar(data, fileName)
    } finally {
      this.uploading = false
    }
  }

  /**
   * 修改昵称：直接委托给 AuthViewModel（页面层唯一提交入口调用）
   *
   * @param auth    登录/用户视图模型
   * @param newName 新昵称（已由页面做过非空校验）
   * @returns true 表示修改成功；false 表示失败（错误信息在 auth.errorMsg 中）
   */
  updateNickname(auth: AuthViewModel, newName: string): Promise<boolean> {
    return auth.updateNickname(newName)
  }

  // 通过 file URI 读取图片为 ArrayBuffer
  private readImagedata(uri: string): ArrayBuffer {
    const file = fileIo.openSync(uri, fileIo.OpenMode.READ_ONLY)
    try {
      const stat = fileIo.statSync(file.fd)
      const buffer = new ArrayBuffer(stat.size)
      fileIo.readSync(file.fd, buffer)
      return buffer
    } finally {
      fileIo.closeSync(file)
    }
  }
}
