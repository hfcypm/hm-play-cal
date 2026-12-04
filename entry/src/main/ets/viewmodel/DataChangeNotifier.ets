/**
 * LazyForEach 数据变化通知器：收敛 IDataSource 的监听器注册与变化通知样板
 * 各 ViewModel 以组合方式共享（而非继承，避免与 @Observed 代理耦合），
 * VM 只需把 IDataSource 四个方法委托给本对象：
 * - reload()：整表替换 → onDataReloaded（键值不变的行组件复用，不重建）
 * - rangeAdd(start, count)：尾部追加 → 逐项 onDataAdd（只创建新增行）
 */
export class DataChangeNotifier {
  private listeners: DataChangeListener[] = [];

  register(listener: DataChangeListener): void {
    if (this.listeners.indexOf(listener) < 0) {
      this.listeners.push(listener);
    }
  }

  unregister(listener: DataChangeListener): void {
    const pos: number = this.listeners.indexOf(listener);
    if (pos >= 0) {
      this.listeners.splice(pos, 1);
    }
  }

  /** 整表重载通知 */
  reload(): void {
    for (const listener of this.listeners) {
      listener.onDataReloaded();
    }
  }

  /** 区间追加通知：逐项 onDataAdd，LazyForEach 只创建新增行、不整表刷新 */
  rangeAdd(startIndex: number, count: number): void {
    for (const listener of this.listeners) {
      for (let i = 0; i < count; i++) {
        listener.onDataAdd(startIndex + i);
      }
    }
  }
}
