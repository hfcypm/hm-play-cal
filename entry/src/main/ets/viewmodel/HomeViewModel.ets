import { HttpError } from 'network';
import { ArticleRepository, articleRepo, FIRST_LOAD_COUNT, LOAD_MORE_COUNT }
  from '../data/ArticleRepository';
import { BannerRepository, bannerRepo } from '../data/BannerRepository';
import { Banner } from '../data/Banner';
import { Article } from '../data/Article';
import { HomeItem } from '../data/home/HomeItem';
import { BannerItem } from '../data/home/BannerItem';
import { ArticleItem } from '../data/home/ArticleItem';

/**
 * 首页 ViewModel：banner + 文章聚合为单一 items 流（banner 恒 index 0）
 * refresh：双接口并发聚合，banner 失败降级、文章失败保留旧列表
 * loadMore：只追加文章 item，不碰 banner
 * 同时实现 IDataSource 作为 LazyForEach 数据源：
 * - refresh 整表替换 → onDataReloaded（键值不变的文章行组件复用，不重建）
 * - loadMore 尾部追加 → onDataAdd（只创建新增行，不整表刷新）
 * items 属性赋值保留：@ObjectLink 第一层观察，驱动 HomeView 空/非空分支切换
 */
@Observed
export class HomeViewModel implements IDataSource {
  items: HomeItem[] = [];
  loadingMore: boolean = false;
  hasMore: boolean = true;
  errorMsg: string = '';
  private listeners: DataChangeListener[] = [];

  async refresh(): Promise<void> {
    this.errorMsg = '';
    articleRepo.reset();
    //banner 与文章接口独立、并发；banner 失败降级为空数组，不影响文章
    const bannerTask: Promise<Banner[]> = bannerRepo.getBanners().catch((_error: HttpError) => {
      const empty: Banner[] = [];
      return empty;
    });
    const articleTask: Promise<Article[]> = articleRepo.take(FIRST_LOAD_COUNT);
    try {
      const articles: Article[] = await articleTask;
      const banners: Banner[] = await bannerTask;
      const newItems: HomeItem[] = [];
      if (banners.length > 0) {
        newItems.push(new BannerItem(banners));
      }
      for (const article of articles) {
        newItems.push(new ArticleItem(article));
      }
      this.items = newItems;
      this.hasMore = articleRepo.hasMore();
      this.notifyReload();
    } catch (error) {
      //文章失败：保留旧 items 完整可用，仅记录错误文案
      this.errorMsg = (error as HttpError).toString();
    }
  }

  async loadMore(): Promise<void> {
    //双守卫：没有更多 / 正在加载，直接返回（onReachEnd 触底会连续触发）
    if (!this.hasMore || this.loadingMore) {
      return;
    }
    this.loadingMore = true;
    try {
      const more: Article[] = await articleRepo.take(LOAD_MORE_COUNT);
      //尾部追加 + onDataAdd 逐项通知：LazyForEach 只创建新增行，已滑出的行不重建
      const startIndex: number = this.items.length;
      for (const article of more) {
        this.items.push(new ArticleItem(article));
      }
      this.hasMore = articleRepo.hasMore();
      this.notifyRangeAdd(startIndex, more.length);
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

  getData(index: number): HomeItem {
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
