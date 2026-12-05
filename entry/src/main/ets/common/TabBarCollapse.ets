/**
 * 底栏收缩信号总线（iOS 26 Liquid Glass 语义：上划收缩 / 下划展开）
 * 各 tab 页在滚动回调中上报纵向偏移，PlayHM 订阅驱动 GlassTabBar 收缩/展开。
 * - 边缘触发：仅在 collapsed 状态变化时通知监听器，避免每个滚动帧触发全树重渲染
 * - 页面不报告时底栏保持展开（安全默认值：Web 页/二级页不参与收缩）
 * - 切页复位由 PlayHM 调 reset()（bus 同步回到展开，防边缘触发状态漂移）
 * - 不走 AppStorage：仅页内存活周期内的临时信号，无需持久化/跨页面总线
 */
export class TabBarCollapse {
  /** 收缩阈值：纵向偏移超过即视为"已上划"（第一行内容滑出可视区的近似值） */
  static readonly COLLAPSE_OFFSET: number = 24;

  /** 状态派生（纯函数，供单测）：纵向偏移超过阈值即收缩 */
  static deriveCollapsed(offsetY: number): boolean {
    return offsetY > TabBarCollapse.COLLAPSE_OFFSET;
  }

  private listeners: ((collapsed: boolean) => void)[] = [];
  private collapsed: boolean = false;

  /** 订阅收缩状态：注册后立即以当前值回调一次（页面挂载侧即时对齐） */
  subscribe(listener: (collapsed: boolean) => void): void {
    if (this.listeners.indexOf(listener) < 0) {
      this.listeners.push(listener);
    }
    listener(this.collapsed);
  }

  unsubscribe(listener: (collapsed: boolean) => void): void {
    const pos: number = this.listeners.indexOf(listener);
    if (pos >= 0) {
      this.listeners.splice(pos, 1);
    }
  }

  /** 页面滚动上报：派生收缩态并边缘触发通知（重复值忽略） */
  report(offsetY: number): void {
    const next: boolean = TabBarCollapse.deriveCollapsed(offsetY);
    if (next === this.collapsed) {
      return;
    }
    this.collapsed = next;
    for (const listener of this.listeners) {
      listener(next);
    }
  }

  /** 复位为展开（切页时调，bus 状态与页面 prop 保持一致） */
  reset(): void {
    this.report(0);
  }

  /** 当前收缩态（纯读取，供测试/调试） */
  isCollapsed(): boolean {
    return this.collapsed;
  }
}

/** 单例：整 App 一条信号（同一时刻只有一个 tab 页面可见） */
export const tabBarCollapse: TabBarCollapse = new TabBarCollapse();
