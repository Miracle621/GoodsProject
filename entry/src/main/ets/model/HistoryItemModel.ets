/**
 * 历史浏览记录模型
 *
 * 记录用户浏览过的商品概要，用于「我的 -> 历史浏览」页展示。
 * 数据保存在本机（PersistenceV2），不依赖后端接口。
 */
export class HistoryItemModel {
  id: number = 0
  productId: number = 0
  productName: string = ''
  cover: string = ''
  price: number = 0
  time: string = ''

  constructor(id: number = 0, productId: number = 0, productName: string = '',
    cover: string = '', price: number = 0, time: string = '') {
    this.id = id
    this.productId = productId
    this.productName = productName
    this.cover = cover
    this.price = price
    this.time = time
  }
}