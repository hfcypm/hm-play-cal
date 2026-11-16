import { HttpError } from 'network';
import { projectRepo, ProjectPage } from '../data/project/ProjectRepository';
import { ProjectTab } from '../data/project/ProjectTab';
import { ProjectItem } from '../data/project/ProjectItem';

/**
 * 项目页 ViewModel：分类 tabs + 当前分类的项目分页列表
 * - loadTabs：拉全部分类并自动选中第一个 tab
 * - selectTab：同步置选中（tab 高亮即刻响应）→ 异步刷新列表；
 *   切分类先清列表进入 loading 态，避免旧分类内容挂着误导
 * - refresh/loadMore：分页游标（nextPage）在 VM，仓库无状态
 * - 竞态守卫：快速切 tab 时按 cid 丢弃迟到响应，防止分类间串台
 * - 实现 IDataSource 作为 LazyForEach 数据源：
 *   refresh 整表替换 → onDataReloaded；loadMore 尾部追加 → onDataAdd
 */
@Observed
export class ProjectViewModel implements IDataSource {
  tabs: ProjectTab[] = [];
  selectedCid: number = -1;
  items: ProjectItem[] = [];
  loadingMore: boolean = false;
  hasMore: boolean = true;
  errorMsg: string = '';
  private nextPage: number = 1;
  private listeners: DataChangeListener[] = [];

  async loadTabs(): Promise<void> {
    this.errorMsg = '';
    try {
      const tabs: ProjectTab[] = await projectRepo.getTabs();
      this.tabs = tabs;
      if (tabs.length > 0) {
        await this.selectTab(tabs[0].id);
      }
    } catch (error) {
      this.errorMsg = (error as HttpError).toString();
    }
  }

  async selectTab(cid: number): Promise<void> {
    //切分类：先清列表 → 内容区进入 loading 态；同分类重点击不清，直接刷新
    if (this.selectedCid !== cid) {
      this.items = [];
      this.hasMore = true;
      this.notifyReload();
    }
    //同步置选中：tab 高亮即刻响应，列表异步刷新
    this.selectedCid = cid;
    await this.refresh();
  }

  async refresh(): Promise<void> {
    this.errorMsg = '';
    const cid: number = this.selectedCid;
    try {
      const page: ProjectPage = await projectRepo.getProjects(cid, 1);
      //竞态守卫：已切走分类的迟到响应直接丢弃
      if (this.selectedCid !== cid) {
        return;
      }
      this.items = page.items;
      //空页防御：over=false 却返回空，封口避免触底死循环
      this.hasMore = page.items.length > 0 && !page.over;
      this.nextPage = 2;
      this.notifyReload();
    } catch (error) {
      if (this.selectedCid !== cid) {
        return;
      }
      this.errorMsg = (error as HttpError).toString();
    }
  }

  async loadMore(): Promise<void> {
    //双守卫：没有更多 / 正在加载（onReachEnd 连续触发）
    if (this.selectedCid < 0 || !this.hasMore || this.loadingMore) {
      return;
    }
    this.loadingMore = true;
    const cid: number = this.selectedCid;
    try {
      const page: ProjectPage = await projectRepo.getProjects(cid, this.nextPage);
      if (this.selectedCid !== cid) {
        return;
      }
      //尾部追加 + onDataAdd 逐项通知：LazyForEach 只创建新增行，已滑出的行不重建
      const startIndex: number = this.items.length;
      for (const item of page.items) {
        this.items.push(item);
      }
      this.hasMore = page.items.length > 0 && !page.over;
      this.nextPage++;
      this.notifyRangeAdd(startIndex, page.items.length);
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

  getData(index: number): ProjectItem {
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
