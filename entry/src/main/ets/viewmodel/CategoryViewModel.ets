import { CategoryModel } from '../model/CategoryModel'
import { GoodsModel, GoodsPage } from '../model/GoodsModel'
import { HomeRepository } from '../repository/HomeRepository'

/**
 * 分类页视图模型
 *
 * 负责分类 Tab 的左侧分类列表和右侧商品列表：
 * - 进入页面时加载分类，并自动加载第一个分类下的商品
 * - 切换分类时请求对应分类商品，带请求序号防止慢响应覆盖新分类数据
 * - 下拉刷新重新加载当前分类商品
 */
@ObservedV2
export class CategoryViewModel {
  private static readonly PAGE_SIZE: number = 50

  @Trace categories: CategoryModel[] = []
  @Trace products: GoodsModel[] = []
  @Trace selectedIndex: number = 0
  @Trace loading: boolean = false
  @Trace message: string = ''
  // 请求代际号：快速切换分类时丢弃过期响应
  private seq: number = 0

  loadCategories(onDone?: () => void): void {
    if (this.loading) {
      return
    }
    this.loading = true
    this.message = ''
    HomeRepository.getCategories().then((categories: CategoryModel[]) => {
      this.categories = categories
      if (this.categories.length > 0) {
        this.selectedIndex = 0
        this.loadProducts(0)
      } else {
        this.products = []
      }
    }).catch((err: Error) => {
      this.message = err.message
    }).finally(() => {
      this.loading = false
      if (onDone !== undefined) {
        onDone()
      }
    })
  }

  select(index: number): void {
    if (index === this.selectedIndex || this.categories.length === 0) {
      return
    }
    this.selectedIndex = index
    this.loadProducts(index)
  }

  reloadSelected(onDone?: () => void): void {
    if (this.categories.length === 0) {
      this.loadCategories(onDone)
      return
    }
    this.loadProducts(this.selectedIndex, onDone)
  }

  private loadProducts(index: number, onDone?: () => void): void {
    const category = this.categories[index]
    if (category === undefined) {
      if (onDone !== undefined) {
        onDone()
      }
      return
    }
    const mySeq: number = ++this.seq
    this.message = ''
    HomeRepository.getProductsByCategory(category.id, 1, CategoryViewModel.PAGE_SIZE)
      .then((page: GoodsPage) => {
        if (mySeq !== this.seq) {
          return
        }
        this.products = page.items
      }).catch((err: Error) => {
        if (mySeq === this.seq) {
          this.message = err.message
          this.products = []
        }
      }).finally(() => {
        if (mySeq === this.seq && onDone !== undefined) {
          onDone()
        }
      })
  }
}