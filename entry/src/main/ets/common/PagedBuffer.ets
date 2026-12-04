/**
 * 单页批次结果：items 为本页数据，over 表示是否最后一页
 * 各分页数据源的统一返回结构（泛型、零依赖，可本地单元测试）
 */
export class PageBatch<T> {
  readonly items: T[];
  readonly over: boolean;

  constructor(items: T[], over: boolean) {
    this.items = items;
    this.over = over;
  }
}

/**
 * 分页缓冲器（泛型纯逻辑）：接口页大小与 UI 消费节奏解耦
 * - take(count)：库存够直接切；不够循环补拉整页直到够数或到底
 * - reset()：下拉刷新时清库存、页码归零
 * - hasMore()：库存非空或未见到底标志
 *
 * 取页器（loader）由使用方注入：
 * - 生产代码注入网络实现（如 data/ArticleLoader 的 loadArticlePage）
 * - 单元测试注入假数据源，无需真实网络
 *
 * 实例归列表 ViewModel 独占持有（不做跨页面共享单例），
 * 配合 VM 的代际守卫杜绝并发交错污染
 */
export class PagedBuffer<T> {
  private buffer: T[] = [];
  private nextServerPage: number = 0;
  private ended: boolean = false;
  private loader: (page: number) => Promise<PageBatch<T>>;

  constructor(loader: (page: number) => Promise<PageBatch<T>>) {
    this.loader = loader;
  }

  reset(): void {
    this.buffer = [];
    this.nextServerPage = 0;
    this.ended = false;
  }

  hasMore(): boolean {
    return this.buffer.length > 0 || !this.ended;
  }

  async take(count: number): Promise<T[]> {
    while (this.buffer.length < count && !this.ended) {
      const batch: PageBatch<T> = await this.loader(this.nextServerPage);
      this.nextServerPage++;
      this.buffer = this.buffer.concat(batch.items);
      //over=true 或返回空页即封口（防御 over=false 却返回空，避免死循环）
      if (batch.over || batch.items.length === 0) {
        this.ended = true;
      }
    }
    const result: T[] = this.buffer.slice(0, count);
    this.buffer = this.buffer.slice(count);
    return result;
  }
}
