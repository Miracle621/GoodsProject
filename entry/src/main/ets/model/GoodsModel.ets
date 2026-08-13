export class GoodsTag {
  name: string = '';
  color: string = '#409eff';

  constructor(name: string = '', color: string = '#409eff') {
    this.name = name
    this.color = color
  }
}

export class GoodsSpec {
  name: string = ''
  values: string[] = []

  constructor(name: string = '', values: string[] = []) {
    this.name = name
    this.values = values
  }
}

export class GoodsModel {
  id: number = 0
  categoryId: number = 0
  categoryName: string = ''
  name: string = ''
  description: string = '' // 富文本 HTML，渲染由视图层处理（阶段五 RichText）
  cover: string = '' // 相对路径 URL，视图层 resolveUrl() 拼接
  images: string[] = [] // 详情图集
  tags: GoodsTag[] = []
  specs: GoodsSpec[] = []
  price: number = 0 // 元
  stock: number = 0
  sales: number = 0
  viewCount: number = 0
  status: number = 1
  createdAt: string = ''
}

export class GoodsPage {
  items: GoodsModel[] = []
  total: number = 0
  page: number = 1
  size: number = 10
  hasMore: boolean = false
}