import { Banner } from '../data/Banner';
import { bannerRepo } from '../data/BannerRepository';
import { Article } from '../data/Article';
import { loadArticlePage } from '../data/ArticleLoader';
import { HomeItem } from '../data/home/HomeItem';
import { BannerItem } from '../data/home/BannerItem';
import { ArticleItem } from '../data/home/ArticleItem';
import { PagedBuffer } from '../common/PagedBuffer';
import { errorDisplayText } from '../common/ErrorText';
import { GenerationGuard } from '../common/GenerationGuard';
import { DataChangeNotifier } from './DataChangeNotifier';

/** 首屏消费条数：接口每页 20 条，缓冲器内部补拉整页凑齐 */
const FIRST_LOAD_COUNT: number = 30;
/** 上拉加载每次消费条数 */
const LOAD_MORE_COUNT: number = 30;

/**
 * 首页 ViewModel：banner + 文章聚合为单一 items 流（banner 恒 index 0）
 * - 分页缓冲器 PagedBuffer 为本 VM 独占实例（非共享单例），刷新/加载不与其他列表串数据
 * - refresh：双接口并发聚合，banner 失败降级、文章失败保留旧列表
 * - loadMore：只追加文章 item，不碰 banner
 * - 竞态守卫（GenerationGuard 代际 + refreshInFlight）：refresh 使代际 +1，
 *   交错的旧代际迟到响应一律丢弃，杜绝"刷新整表替换后又被旧 loadMore 追加脏数据"
 * - 错误文案走 errorDisplayText 收口：详情进日志，界面展示多语言通用文案
 * - 实现 IDataSource 作为 LazyForEach 数据源（监听器/通知委托 DataChangeNotifier）：
 *   refresh 整表替换 → onDataReloaded；loadMore 尾部追加 → onDataAdd
 */
@Observed
export class HomeViewModel implements IDataSource {
  items: HomeItem[] = [];
  loadingMore: boolean = false;
  hasMore: boolean = true;
  errorMsg: ResourceStr = '';
  //文章分页缓冲器：独占实例，取页器注入网络实现
  private feed: PagedBuffer<Article> = new PagedBuffer<Article>(loadArticlePage);
  //IDataSource 监听器与变化通知
  private notifier: DataChangeNotifier = new DataChangeNotifier();
  //操作代际守卫：refresh 递增代际，旧代际的迟到响应按此丢弃（纯逻辑可单测）
  private guard: GenerationGuard = new GenerationGuard();
  //refresh 进行中：期间拒绝 loadMore 交错
  private refreshInFlight: boolean = false;

  async refresh(): Promise<void> {
    const generation: number = this.guard.begin();
    this.refreshInFlight = true;
    this.errorMsg = '';
    this.feed.reset();
    //banner 与文章接口独立、并发；banner 失败降级为空数组，不影响文章
    const bannerTask: Promise<Banner[]> = bannerRepo.getBanners().catch((_error: Object) => {
      const empty: Banner[] = [];
      return empty;
    });
    const articleTask: Promise<Article[]> = this.feed.take(FIRST_LOAD_COUNT);
    try {
      const articles: Article[] = await articleTask;
      const banners: Banner[] = await bannerTask;
      //请求期间发生了更新的 refresh/loadMore：本响应已过期，直接丢弃
      if (this.guard.isStale(generation)) {
        return;
      }
      const newItems: HomeItem[] = [];
      if (banners.length > 0) {
        newItems.push(new BannerItem(banners));
      }
      for (const article of articles) {
        newItems.push(new ArticleItem(article));
      }
      this.items = newItems;
      this.hasMore = this.feed.hasMore();
      this.notifier.reload();
    } catch (error) {
      //文章失败：保留旧 items 完整可用，仅记录错误文案（详情进日志）
      if (this.guard.isStale(generation)) {
        return;
      }
      this.errorMsg = errorDisplayText(error);
    } finally {
      this.refreshInFlight = false;
    }
  }

  async loadMore(): Promise<void> {
    //三守卫：没有更多 / 正在加载 / 刷新中（onReachEnd 触底会连续触发）
    if (!this.hasMore || this.loadingMore || this.refreshInFlight) {
      return;
    }
    this.loadingMore = true;
    const generation: number = this.guard.current();
    try {
      const more: Article[] = await this.feed.take(LOAD_MORE_COUNT);
      //期间发生了 refresh：items 已被整表替换，追加会串数据，丢弃
      if (this.guard.isStale(generation)) {
        return;
      }
      //尾部追加 + onDataAdd 逐项通知：LazyForEach 只创建新增行，已滑出的行不重建
      const startIndex: number = this.items.length;
      for (const article of more) {
        this.items.push(new ArticleItem(article));
      }
      this.hasMore = this.feed.hasMore();
      this.notifier.rangeAdd(startIndex, more.length);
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

  getData(index: number): HomeItem {
    return this.items[index];
  }

  registerDataChangeListener(listener: DataChangeListener): void {
    this.notifier.register(listener);
  }

  unregisterDataChangeListener(listener: DataChangeListener): void {
    this.notifier.unregister(listener);
  }
}
