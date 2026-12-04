/**
 * 请求代际守卫（纯逻辑、无平台依赖，可本地单元测试）：
 * 分页列表中 refresh 与 loadMore 可能交错执行，迟到的旧响应若直接落地会串数据。
 * 语义：
 * - "刷新类"操作开始时 begin()：代际 +1 并返回本代标识，此前发出的请求即告过期
 * - "追加类"操作（loadMore）开始时 current() 只读捕获当前代，不递增
 * - 异步响应落地前 isStale(标识) 判定：被更新的操作取代 → 丢弃
 *
 * 用法（ViewModel）：
 * ```
 * async refresh(): Promise<void> {
 *   const generation: number = this.guard.begin();
 *   ...
 *   if (this.guard.isStale(generation)) { return; }  // 落地前校验
 * }
 * async loadMore(): Promise<void> {
 *   const generation: number = this.guard.current();
 *   ...
 *   if (this.guard.isStale(generation)) { return; }
 * }
 * ```
 */
export class GenerationGuard {
  private generation: number = 0;

  /** 开始新操作：代际 +1 并返回本代标识 */
  begin(): number {
    this.generation += 1;
    return this.generation;
  }

  /** 当前代际标识（loadMore 等不递增代际的操作只读捕获用） */
  current(): number {
    return this.generation;
  }

  /** 给定代际标识是否已过期（被更新的 begin() 取代） */
  isStale(generation: number): boolean {
    return generation !== this.generation;
  }
}
