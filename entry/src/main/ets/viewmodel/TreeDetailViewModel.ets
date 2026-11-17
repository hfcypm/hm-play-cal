import { HttpError } from 'network';
import { treeRepo, TreeArticlePage } from '../data/tree/TreeRepository';
import { Article } from '../data/Article';

/**
 * 体系文章列表 ViewModel：固定二级目录（cid）下的文章分页，页码游标（从 0 起）在 VM
 * 每个 TabContent 独立持有一个实例：切目录 = 切 TabContent 换 VM，互不干扰；
 * 滑走数据保留（滑回不重拉），下拉刷新整表重载
 * 实现 IDataSource 作为 LazyForEach 数据源：
 * refresh 整表替换 → onDataReloaded；loadMore 尾部追加 → onDataAdd
 */
@Observed
export class TreeDetailViewModel implements IDataSource {
  items: Article[] = [];
  loadingMore: boolean = false;
  hasMore: boolean = true;
  errorMsg: string = '';
  private cid: number = -1;
  private nextPage: number = 0;
  private listeners: DataChangeListener[] = [];

  /** 绑定二级目录 id：VM 随 TabContent 创建，生命周期内 cid 不变 */
  bindCid(cid: number): void {
    this.cid = cid;
  }

  async refresh(): Promise<void> {
    this.errorMsg = '';
    try {
      const page: TreeArticlePage = await treeRepo.getArticles(this.cid, 0);
      this.items = page.articles;
      //空页防御：over=false 却返回空，封口避免触底死循环
      this.hasMore = page.articles.length > 0 && !page.over;
      this.nextPage = 1;
      this.notifyReload();
    } catch (error) {
      this.errorMsg = (error as HttpError).toString();
    }
  }

  async loadMore(): Promise<void> {
    //双守卫：没有更多 / 正在加载（onReachEnd 连续触发）
    if (this.cid < 0 || !this.hasMore || this.loadingMore) {
      return;
    }
    this.loadingMore = true;
    try {
      const page: TreeArticlePage = await treeRepo.getArticles(this.cid, this.nextPage);
      //尾部追加 + onDataAdd 逐项通知：LazyForEach 只创建新增行，已滑出的行不重建
      const startIndex: number = this.items.length;
      for (const article of page.articles) {
        this.items.push(article);
      }
      this.hasMore = page.articles.length > 0 && !page.over;
      this.nextPage++;
      this.notifyRangeAdd(startIndex, page.articles.length);
    } catch (error) {
      //上拉失败不打断列表：footer 收起，下次触底自动重试
    } finally {
      this.loadingMore = false;
    }
  }

  // ---------- IDataSource 实现：LazyForEach 按需拉取 + 数据变化通知 ----------

  totalCount(): number {
    return this.items.length;
  }

  getData(index: number): Article {
    return this.items[index];
  }

  registerDataChangeListener(listener: DataChangeListener): void {
    if (this.listeners.indexOf(listener) < 0) {
      this.listeners.push(listener);
    }
  }

  unregisterDataChangeListener(listener: DataChangeListener): void {
    const pos: number = this.listeners.indexOf(listener);
    if (pos >= 0) {
      this.listeners.splice(pos, 1);
    }
  }

  private notifyReload(): void {
    for (const listener of this.listeners) {
      listener.onDataReloaded();
    }
  }

  private notifyRangeAdd(startIndex: number, count: number): void {
    for (const listener of this.listeners) {
      for (let i = 0; i < count; i++) {
        listener.onDataAdd(startIndex + i);
      }
    }
  }
}
