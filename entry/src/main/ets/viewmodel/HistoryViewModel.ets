import { HistoryItemModel } from '../model/HistoryItemModel'
import { getHistoryItems, removeHistoryItem, clearHistory } from '../repository/HistoryRepository'

/**
 * 历史浏览视图模型
 *
 * 从本地仓库读取/操作浏览记录，供历史浏览页展示。
 */
@ObservedV2
export class HistoryViewModel {
  @Trace items: HistoryItemModel[] = []
  @Trace message: string = ''

  load(): void {
    this.items = getHistoryItems()
    this.message = ''
  }

  remove(id: number): void {
    removeHistoryItem(id)
    this.items = getHistoryItems()
  }

  clear(): void {
    clearHistory()
    this.items = []
  }
}