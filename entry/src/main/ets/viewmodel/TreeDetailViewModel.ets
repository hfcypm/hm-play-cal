import { treeRepo } from '../data/tree/TreeRepository';
import { Article } from '../data/Article';
import { PageBatch } from '../common/PagedBuffer';
import { errorDisplayText } from '../common/ErrorText';
import { GenerationGuard } from '../common/GenerationGuard';
import { DataChangeNotifier } from './DataChangeNotifier';

/**
 * 体系文章列表 ViewModel：固定二级目录（cid）下的文章分页，页码游标（从 0 起）在 VM
 * 每个 TabContent 独立持有一个实例：切目录 = 切 TabContent 换 VM，互不干扰；
 * 滑走数据保留（滑回不重拉），下拉刷新整表重载
 * - 竞态守卫（generation）：refresh 与 loadMore 交错时旧代际迟到响应丢弃
 * - 实现 IDataSource 作为 LazyForEach 数据源（监听器/通知委托 DataChangeNotifier）：
 *   refresh 整表替换 → onDataReloaded；loadMore 尾部追加 → onDataAdd
 */
@Observed
export class TreeDetailViewModel implements IDataSource {
  items: Article[] = [];
  loadingMore: boolean = false;
  hasMore: boolean = true;
  errorMsg: ResourceStr = '';
  private cid: number = -1;
  private nextPage: number = 0;
  //IDataSource 监听器与变化通知
  private notifier: DataChangeNotifier = new DataChangeNotifier();
  //操作代际守卫：refresh 递增代际，旧代际的迟到响应按此丢弃（纯逻辑可单测）
  private guard: GenerationGuard = new GenerationGuard();
  //refresh 进行中：期间拒绝 loadMore 交错
  private refreshInFlight: boolean = false;

  /** 绑定二级目录 id：VM 随 TabContent 创建，生命周期内 cid 不变 */
  bindCid(cid: number): void {
    this.cid = cid;
  }

  async refresh(): Promise<void> {
    const generation: number = this.guard.begin();
    this.refreshInFlight = true;
    this.errorMsg = '';
    try {
      const batch: PageBatch<Article> = await treeRepo.getArticles(this.cid, 0);
      //期间发生了更新的操作：本响应已过期，丢弃
      if (this.guard.isStale(generation)) {
        return;
      }
      this.items = batch.items;
      //空页防御：over=false 却返回空，封口避免触底死循环
      this.hasMore = batch.items.length > 0 && !batch.over;
      this.nextPage = 1;
      this.notifier.reload();
    } catch (error) {
      if (this.guard.isStale(generation)) {
        return;
      }
      this.errorMsg = errorDisplayText(error);
    } finally {
      this.refreshInFlight = false;
    }
  }

  async loadMore(): Promise<void> {
    //守卫：未绑定目录 / 没有更多 / 正在加载 / 刷新中（onReachEnd 连续触发）
    if (this.cid < 0 || !this.hasMore || this.loadingMore || this.refreshInFlight) {
      return;
    }
    this.loadingMore = true;
    const generation: number = this.guard.current();
    try {
      const batch: PageBatch<Article> = await treeRepo.getArticles(this.cid, this.nextPage);
      //期间发生了 refresh：items 已被整表替换，追加会串数据，丢弃
      if (this.guard.isStale(generation)) {
        return;
      }
      //尾部追加 + onDataAdd 逐项通知：LazyForEach 只创建新增行，已滑出的行不重建
      const startIndex: number = this.items.length;
      for (const article of batch.items) {
        this.items.push(article);
      }
      this.hasMore = batch.items.length > 0 && !batch.over;
      this.nextPage++;
      this.notifier.rangeAdd(startIndex, batch.items.length);
    } catch (error) {
      //上拉失败不打断列表：footer 收起，下次触底自动重试
    } finally {
      this.loadingMore = false;
    }
  }

  // ---------- IDataSource 实现：LazyForEach 按需拉取 + 数据变化通知（委托 notifier） ----------

  totalCount(): number {
    return this.items.length;
  }

  getData(index: number): Article {
    return this.items[index];
  }

  registerDataChangeListener(listener: DataChangeListener): void {
    this.notifier.register(listener);
  }

  unregisterDataChangeListener(listener: DataChangeListener): void {
    this.notifier.unregister(listener);
  }
}
