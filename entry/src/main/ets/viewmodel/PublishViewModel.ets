import { photoAccessHelper } from '@kit.MediaLibraryKit'
import { FeedPost } from '../model/FeedModel'
import { FeedRepository } from '../repository/FeedRepository'
import { fileIo } from '@kit.CoreFileKit'

@ObservedV2
export class PublishViewModel {
  @Trace content: string = '' // 正文（TextArea 双向驱动）
  @Trace selectedImages: string[] = [] // 本地图片 uri（最多 9 张）
  @Trace publishing: boolean = false // 发布中（含上传+提交），防连点
  @Trace progress: string = '' // 进度文案："上传中 2/5"（9 图时可见 UI 反馈）
  //  选图
  async pickImages(): Promise<void> {
    if (this.selectedImages.length >= 9) {
      return
    }
    const options = new photoAccessHelper.PhotoSelectOptions()
    options.MIMEType = photoAccessHelper.PhotoViewMIMETypes.IMAGE_TYPE
    options.maxSelectNumber = 9 - this.selectedImages.length

    const picker = new photoAccessHelper.PhotoViewPicker()
    const res: photoAccessHelper.PhotoSelectResult = await picker.select(options)
    if (!res || res.photoUris.length === 0) { //  用户取消
      return
    }
    this.selectedImages = this.selectedImages.concat(res.photoUris) //  新数组赋值，@trace 触发刷新
  }

  //  删除单张
  removeImage(index: number): void {
    this.selectedImages = this.selectedImages.filter((_: string, i: number) => i !== index)
  }

  //  创建动态
  publish(): Promise<FeedPost> {
    const text = this.content.trim()
    if (text.length === 0) {
      return Promise.reject(new Error('说点什么吧'))
    }
    if (text.length > 500) {
      return Promise.reject(new Error('内容不能超过 500 字'))
    }
    if (this.publishing) {
      return Promise.reject(new Error('正在发布中···'))
    }
    this.publishing = true
    this.progress = ''
    //   顺序上传所有图片（勿并发：9 图并发会给服务器和进度展示都添乱）
    return new Promise((res, rej) => {
      const urls: string[] = []
      const uploadChain: Promise<void> = this.selectedImages.reduce(
        (chain: Promise<void>, uri: string, index: number) => {
          return chain.then(async () => {
            this.progress = `上传中 ${index + 1}/${this.selectedImages.length}`
            const data = this.readImageData(uri)
            const fileName = uri.substring(uri.lastIndexOf('/') + 1)
            urls.push(await FeedRepository.uploadImage(data, fileName))
          })
        },
        Promise.resolve()
      )
      //  全部传完 -> 创建动态
      uploadChain
        .then(() => FeedRepository.createPost(text, urls))
        .then((post: FeedPost) => {
          //  成功：清空表单
          this.content = ''
          this.selectedImages = []
          this.progress = ''
          res(post)
        }).catch((err: Error) => rej(err))   // 上传/发布失败原样抛（3003 频控等 message 直通 toast）
        .finally(() => {
          this.publishing = false
        })
    })
  }

  private readImageData(uri: string): ArrayBuffer {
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