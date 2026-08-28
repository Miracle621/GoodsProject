import { PersistenceV2 } from '@kit.ArkUI'
import { HistoryItemModel } from '../model/HistoryItemModel'

/**
 * 历史浏览本地仓库
 *
 * 后端暂无浏览记录接口，使用 PersistenceV2 将最近浏览的商品保存在本机。
 * 提供新增（按商品去重并保留最近 50 条）、删除、清空能力。
 */
const HISTORY_KEY: string = 'browse_history'
const HISTORY_MAX_SIZE: number = 50

@ObservedV2
class HistoryStore {
  @Trace items: HistoryItemModel[] = []
}

function getStore(): HistoryStore | undefined {
  return PersistenceV2.connect(HistoryStore, HISTORY_KEY, () => new HistoryStore())
}

export function getHistoryItems(): HistoryItemModel[] {
  const store = getStore()
  return store ? store.items : []
}

export function addHistoryItem(item: HistoryItemModel): void {
  const store = getStore()
  if (!store) {
    return
  }
  // 同商品去重：已存在则移除旧记录，把最新浏览放到最前面
  const filtered = store.items.filter((old: HistoryItemModel) => old.productId !== item.productId)
  store.items = [item].concat(filtered).slice(0, HISTORY_MAX_SIZE)
  PersistenceV2.save(HISTORY_KEY)
}

export function removeHistoryItem(id: number): void {
  const store = getStore()
  if (!store) {
    return
  }
  store.items = store.items.filter((item: HistoryItemModel) => item.id !== id)
  PersistenceV2.save(HISTORY_KEY)
}

export function clearHistory(): void {
  const store = getStore()
  if (!store) {
    return
  }
  store.items = []
  PersistenceV2.save(HISTORY_KEY)
}