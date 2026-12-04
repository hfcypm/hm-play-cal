import { projectRepo } from '../data/project/ProjectRepository';
import { ProjectTab } from '../data/project/ProjectTab';
import { ProjectItem } from '../data/project/ProjectItem';
import { PageBatch } from '../common/PagedBuffer';
import { errorDisplayText } from '../common/ErrorText';
import { GenerationGuard } from '../common/GenerationGuard';
import { DataChangeNotifier } from './DataChangeNotifier';

/**
 * 项目页 ViewModel：分类 tabs + 当前分类的项目分页列表
 * - loadTabs：拉全部分类并自动选中第一个 tab
 * - selectTab：同步置选中（tab 高亮即刻响应）→ 异步刷新列表；
 *   切分类先清列表进入 loading 态，避免旧分类内容挂着误导
 * - refresh/loadMore：分页游标（nextPage）在 VM，仓库无状态
 * - 竞态守卫：generation 代际 + cid 双重校验，快速切 tab / 刷新与上拉交错时
 *   按代际与分类丢弃迟到响应，防止串台
 * - 实现 IDataSource 作为 LazyForEach 数据源（监听器/通知委托 DataChangeNotifier）：
 *   refresh 整表替换 → onDataReloaded；loadMore 尾部追加 → onDataAdd
 */
@Observed
export class ProjectViewModel implements IDataSource {
  tabs: ProjectTab[] = [];
  selectedCid: number = -1;
  items: ProjectItem[] = [];
  loadingMore: boolean = false;
  hasMore: boolean = true;
  errorMsg: ResourceStr = '';
  private nextPage: number = 1;
  //IDataSource 监听器与变化通知
  private notifier: DataChangeNotifier = new DataChangeNotifier();
  //操作代际守卫：refresh 递增代际，旧代际的迟到响应按此丢弃（纯逻辑可单测）
  private guard: GenerationGuard = new GenerationGuard();
  //refresh 进行中：期间拒绝 loadMore 交错
  private refreshInFlight: boolean = false;

  async loadTabs(): Promise<void> {
    this.errorMsg = '';
    try {
      const tabs: ProjectTab[] = await projectRepo.getTabs();
      this.tabs = tabs;
      if (tabs.length > 0) {
        await this.selectTab(tabs[0].id);
      }
    } catch (error) {
      this.errorMsg = errorDisplayText(error);
    }
  }

  async selectTab(cid: number): Promise<void> {
    //切分类：先清列表 → 内容区进入 loading 态；同分类重点击不清，直接刷新
    if (this.selectedCid !== cid) {
      this.items = [];
      this.hasMore = true;
      this.notifier.reload();
    }
    //同步置选中：tab 高亮即刻响应，列表异步刷新
    this.selectedCid = cid;
    await this.refresh();
  }

  async refresh(): Promise<void> {
    const generation: number = this.guard.begin();
    this.refreshInFlight = true;
    this.errorMsg = '';
    const cid: number = this.selectedCid;
    try {
      const batch: PageBatch<ProjectItem> = await projectRepo.getProjects(cid, 1);
      //竞态守卫：已切走分类或已被更新操作覆盖的迟到响应直接丢弃
      if (this.guard.isStale(generation) || this.selectedCid !== cid) {
        return;
      }
      this.items = batch.items;
      //空页防御：over=false 却返回空，封口避免触底死循环
      this.hasMore = batch.items.length > 0 && !batch.over;
      this.nextPage = 2;
      this.notifier.reload();
    } catch (error) {
      if (this.guard.isStale(generation) || this.selectedCid !== cid) {
        return;
      }
      this.errorMsg = errorDisplayText(error);
    } finally {
      this.refreshInFlight = false;
    }
  }

  async loadMore(): Promise<void> {
    //守卫：未选分类 / 没有更多 / 正在加载 / 刷新中（onReachEnd 连续触发）
    if (this.selectedCid < 0 || !this.hasMore || this.loadingMore || this.refreshInFlight) {
      return;
    }
    this.loadingMore = true;
    const cid: number = this.selectedCid;
    const generation: number = this.guard.current();
    try {
      const batch: PageBatch<ProjectItem> = await projectRepo.getProjects(cid, this.nextPage);
      //竞态守卫：切分类/刷新期间到达的迟到响应直接丢弃
      if (this.guard.isStale(generation) || this.selectedCid !== cid) {
        return;
      }
      //尾部追加 + onDataAdd 逐项通知：LazyForEach 只创建新增行，已滑出的行不重建
      const startIndex: number = this.items.length;
      for (const item of batch.items) {
        this.items.push(item);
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

  getData(index: number): ProjectItem {
    return this.items[index];
  }

  registerDataChangeListener(listener: DataChangeListener): void {
    this.notifier.register(listener);
  }

  unregisterDataChangeListener(listener: DataChangeListener): void {
    this.notifier.unregister(listener);
  }
}
