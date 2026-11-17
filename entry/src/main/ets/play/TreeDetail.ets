import { TreeChapter } from '../data/tree/TreeChapter';
import { TreeSection } from '../data/tree/TreeSection';
import { Article } from '../data/Article';
import { TreeDetailViewModel } from '../viewmodel/TreeDetailViewModel';
import { WebDetailParam } from './WebDetail';
import { ThemeManager, ThemePalette } from '../common/ThemeManager';

/**
 * 体系详情页（NavDestination，router_map 注册为 TreeDetail）：
 * - 顶栏：玻璃圆钮返回 + 一级分类名
 * - 二级目录：横向可滚胶囊条 + 滑动 Tabs 双向联动（点击胶囊/左右滑内容互通，
 *   选中项自动滚到胶囊条中央，点到边缘目录时整条自动露出后续）
 * - 内容：每个二级目录独立 TabContent + 独立 VM（固定 cid 分页互不干扰），
 *   首次滑入才加载，滑走数据保留（滑回不重拉）；Refresh + List + LazyForEach
 * - 文章卡片点击 → WebDetail
 */

@Builder
export function TreeDetailPageBuilder() {
  TreeDetail();
}

/** 路由参数：体系页 pushPath 传入（整个一级分类：名称 + 二级目录列表） */
export class TreeDetailParam {
  chapter: TreeChapter;

  constructor(chapter: TreeChapter) {
    this.chapter = chapter;
  }
}

@Component
struct TreeDetail {
  //二级目录列表：路由参数带来的 chapter.sections
  @State sections: TreeSection[] = [];
  //当前选中二级目录序号：胶囊条高亮与 Tabs 内容双绑定
  @State currentIndex: number = 0;
  chapterName: string = '';
  //胶囊条滚动控制器：驱动选中项滚到中央
  scroller: Scroller = new Scroller();
  navPathStack: NavPathStack = new NavPathStack();
  //主题订阅：页面渐变/胶囊/文字配色随深浅色切换
  @StorageProp('themeIsDark') isDark: boolean = false;

  build() {
    NavDestination() {
      Column() {
        //顶栏：玻璃圆钮返回 + 一级分类名
        Row() {
          Stack() {
            Image($r('app.media.ic_back'))
              .width(18)
              .height(18)
              .fillColor(this.pal().textPrimary);
          }
          .width(36)
          .height(36)
          .borderRadius(18)
          .backgroundColor(this.pal().cardBg)
          .border({ width: 0.5, color: this.pal().cardBorder })
          .onClick(() => {
            this.navPathStack.pop();
          });

          Text(this.chapterName)
            .fontSize(18)
            .fontWeight(FontWeight.Bold)
            .fontColor(this.pal().textPrimary)
            .maxLines(1)
            .textOverflow({ overflow: TextOverflow.Ellipsis })
            .margin({ left: 12 })
            .layoutWeight(1);
        }
        .width('100%')
        .padding({ left: 15, right: 15, top: 8 })
        .height(52);

        //二级目录胶囊条（数量不定，横向可滚）
        this.SectionBarBuild();

        //内容：滑动 Tabs，每个二级目录一个 TabContent（内置 bar 隐藏，胶囊条即 tab 栏）
        if (this.sections.length === 0) {
          //空目录兜底：该分类下没有二级目录
          Column() {
            Text($r('app.string.tree_no_sections'))
              .fontSize(14)
              .fontColor(this.pal().textTertiary);
          }
          .width('100%')
          .layoutWeight(1)
          .justifyContent(FlexAlign.Center);
        } else {
          Tabs({ index: this.currentIndex }) {
            ForEach(this.sections, (section: TreeSection, index: number) => {
              TabContent() {
                TreeArticleListView({
                  section: section,
                  ownIndex: index,
                  activeIndex: this.currentIndex,
                  navPathStack: this.navPathStack
                });
              };
            }, (section: TreeSection, index: number) => `${section.id}_${index}`);
          }
          //内置 bar 彻底移除（高度归零），胶囊条独立在外承担 tab 栏职责
          .barHeight(0)
          .animationDuration(280)
          .width('100%')
          .layoutWeight(1)
          //滑动切目录：同步胶囊高亮 + 选中项滚到条中央
          .onChange((index: number) => {
            this.currentIndex = index;
            this.scroller.scrollToIndex(index, true, ScrollAlign.CENTER);
          });
        }
      }
      .width('100%')
      .height('100%');
    }
    .hideTitleBar(true)
    .backgroundColor(this.pal().bgTop)
    .linearGradient({
      angle: 180,
      colors: [[this.pal().bgTop, 0.0], [this.pal().bgMid, 0.4], [this.pal().bgBottom, 1.0]]
    })
    .onReady((ctx: NavDestinationContext) => {
      this.navPathStack = ctx.pathStack;
      const param: TreeDetailParam = ctx.pathInfo.param as TreeDetailParam;
      this.chapterName = param.chapter.name;
      this.sections = param.chapter.sections;
    });
  }

  //二级目录胶囊条：横向可滚 List，选中态亮玻璃胶囊 + 深字，点击切 Tabs 内容
  //选中项滚到条中央：点到屏幕边缘的目录时整条自动滑动露出后续，无需先滑动再点击
  @Builder
  SectionBarBuild() {
    List({ space: 8, scroller: this.scroller }) {
      ForEach(this.sections, (section: TreeSection, index: number) => {
        ListItem() {
          Text(section.name)
            .fontSize(13)
            .fontWeight(this.currentIndex === index ? FontWeight.Medium : FontWeight.Normal)
            .fontColor(this.currentIndex === index ? this.pal().textPrimary : this.pal().textSecondary)
            .padding({ left: 14, right: 14, top: 7, bottom: 7 })
            .borderRadius(16)
            .backgroundColor(this.currentIndex === index ? this.pal().pillBg : this.pal().cardBg)
            .animation({ duration: 250, curve: Curve.EaseOut })
            .onClick(() => {
              //只改 currentIndex：Tabs({index}) 绑定驱动内容切换（自带切换动画）
              this.currentIndex = index;
              this.scroller.scrollToIndex(index, true, ScrollAlign.CENTER);
            });
        }
      }, (section: TreeSection, index: number) => `${section.id}_${index}`);
    }
    .listDirection(Axis.Horizontal)
    .scrollBar(BarState.Off)
    .edgeEffect(EdgeEffect.Spring)
    .width('100%')
    //显式定高：List 未设尺寸时默认铺满父容器，会把下方 layoutWeight(1) 的内容区挤成 0 高
    .height(50)
    .padding({ left: 15, right: 15, top: 8, bottom: 8 });
  }

  pal(): ThemePalette {
    return this.isDark ? ThemePalette.dark() : ThemePalette.light();
  }
}

/**
 * 二级目录文章列表：Refresh + List + LazyForEach（下拉刷新/上拉加载/到底提示）
 * 首次激活才加载：首目录 aboutToAppear 兜底，其余目录经 @Prop activeIndex 的 @Watch 触发；
 * 每个实例持有独立 VM（cid 绑定后不变），TabContent 常驻 → 滑走数据保留，滑回不重拉
 */
@Component
struct TreeArticleListView {
  //二级目录：TabContent 创建时由 ForEach 注入，生命周期内不变（普通成员即可）
  section: TreeSection = new TreeSection(-1, '');
  //自己在 Tabs 中的序号：与 activeIndex 比对判断是否激活
  ownIndex: number = 0;
  //当前激活序号：父组件 @State 同步下来，@Watch 驱动首次滑入加载
  @Prop @Watch('onActiveChange') activeIndex: number = 0;
  //导航栈：文章卡片点击 push WebDetail
  navPathStack: NavPathStack = new NavPathStack();
  @State vm: TreeDetailViewModel = new TreeDetailViewModel();
  //Refresh 转圈开关：$$ 双向绑给 Refresh，refresh 完成后置 false 收起
  @State isRefreshing: boolean = false;
  //是否已触发过首次加载：滑入加载一次，滑回不重拉
  private started: boolean = false;
  //主题订阅：加载/错误态/卡片配色随深浅色切换
  @StorageProp('themeIsDark') isDark: boolean = false;

  aboutToAppear(): void {
    this.vm.bindCid(this.section.id);
    //首目录：Tabs 首帧即激活，@Watch 不触发，这里兜底启动
    if (this.activeIndex === this.ownIndex) {
      this.startLoad();
    }
  }

  //滑入激活：首次才发起加载
  onActiveChange(): void {
    if (this.activeIndex === this.ownIndex) {
      this.startLoad();
    }
  }

  startLoad(): void {
    if (!this.started) {
      this.started = true;
      this.vm.refresh();
    }
  }

  build() {
    Column() {
      if (this.vm.items.length === 0 && this.vm.errorMsg !== '') {
        this.ErrorState();
      } else {
        Refresh({ refreshing: $$this.isRefreshing }) {
          if (this.vm.items.length === 0) {
            this.LoadingState();
          } else {
            List({ space: 8 }) {
              LazyForEach(this.vm, (article: Article) => {
                ListItem() {
                  //文章卡片点击 → Web 详情页：带链接 + 标题
                  TreeArticleCard({ article: article })
                    .onClick(() => {
                      this.navPathStack.pushPath({
                        name: 'WebDetail',
                        param: new WebDetailParam(article.link, article.title)
                      });
                    });
                };
              }, (article: Article) => article.id.toString());

              //footer 槽位：固定 48 高，加载中/到底/空置三态在同一位置切换
              //槽位高度恒定，loadingMore 翻转只是原位换内容，不产生列表插入位移
              ListItem() {
                if (this.vm.loadingMore) {
                  Row({ space: 8 }) {
                    LoadingProgress().width(24).height(24);
                    Text($r('app.string.common_loading')).fontSize(12).fontColor(this.pal().textTertiary);
                  }
                  .width('100%')
                  .height(48)
                  .justifyContent(FlexAlign.Center);
                } else if (!this.vm.hasMore) {
                  Row() {
                    Text($r('app.string.list_no_more')).fontSize(12).fontColor(this.pal().textTertiary);
                  }
                  .width('100%')
                  .height(48)
                  .justifyContent(FlexAlign.Center);
                } else {
                  //空置态：同样占 48 高，保证三态高度一致
                  Row().width('100%').height(48);
                }
              };

              //底部收尾留白：悬浮底栏高 60 + 视觉间距 12，最后一个卡片可完整滚出底栏区域
              ListItem() {
                Row().height(72).width('100%');
              };
            }
            .scrollBar(BarState.Off)
            .width('100%')
            .height('100%')
            //可视区外上下各预加载 5 行，快滑不露白底；配合 LazyForEach 按需创建
            .cachedCount(5)
            //List 自身回弹关掉，下拉手势让位给 Refresh
            .edgeEffect(EdgeEffect.None)
            .onReachEnd(() => {
              this.vm.loadMore();
            });
          }
        }
        .onRefreshing(() => {
          this.doRefresh();
        })
        .width('100%')
        .layoutWeight(1);
      }
    }
    .width('100%')
    .layoutWeight(1);
  }

  async doRefresh(): Promise<void> {
    await this.vm.refresh();
    this.isRefreshing = false;
  }

  pal(): ThemePalette {
    return this.isDark ? ThemePalette.dark() : ThemePalette.light();
  }

  @Builder
  LoadingState() {
    Column({ space: 12 }) {
      LoadingProgress().width(40).height(40);
      Text($r('app.string.common_loading')).fontSize(14).fontColor(this.pal().textTertiary);
    }
    .width('100%')
    .layoutWeight(1)
    .justifyContent(FlexAlign.Center);
  }

  @Builder
  ErrorState() {
    Column({ space: 16 }) {
      Text(this.vm.errorMsg)
        .fontSize(14)
        .fontColor(this.pal().textSecondary)
        .textAlign(TextAlign.Center);
      Button($r('app.string.common_retry')).onClick(() => {
        this.vm.refresh();
      });
    }
    .width('100%')
    .layoutWeight(1)
    .justifyContent(FlexAlign.Center);
  }
}

/**
 * 文章卡片：标题/章节/作者行（样式同首页 ArticleItemView，体系页独立持有）
 * @ObjectLink 观察 Article，为后续行内状态变化预留
 */
@Component
struct TreeArticleCard {
  @ObjectLink article: Article;
  //主题订阅：卡片配色/文字色随深浅色切换
  @StorageProp('themeIsDark') isDark: boolean = false;

  build() {
    Column({ space: 6 }) {
      Text(this.article.title)
        .fontSize(15)
        .fontWeight(FontWeight.Medium)
        .fontColor(this.pal().textPrimary)
        .maxLines(2)
        .textOverflow({ overflow: TextOverflow.Ellipsis })
        .width('100%');
      Text(this.article.chapter)
        .fontSize(12)
        .fontColor(this.pal().textSecondary)
        .maxLines(1)
        .textOverflow({ overflow: TextOverflow.Ellipsis })
        .width('100%');
      Row({ space: 12 }) {
        Text(this.article.author)
          .fontSize(11)
          .fontColor(this.pal().textTertiary)
          .layoutWeight(1)
          .maxLines(1)
          .textOverflow({ overflow: TextOverflow.Ellipsis });
        Text(this.article.time)
          .fontSize(11)
          .fontColor(this.pal().textTertiary);
      }
      .width('100%');
    }
    .alignItems(HorizontalAlign.Start)
    .padding(14)
    //玻璃卡片三件套（去掉磨砂省滚动高斯采样，稍高不透明度补质感，同首页）
    .borderRadius(16)
    .backgroundColor(this.pal().cardBg)
    .border({ width: 0.5, color: this.pal().cardBorder })
    .shadow({ radius: 10, color: this.pal().cardShadow, offsetY: 4 })
    //卡片左右边距随内容滚动，列表区域保持全幅
    .margin({ left: 12, right: 12 });
  }

  pal(): ThemePalette {
    return this.isDark ? ThemePalette.dark() : ThemePalette.light();
  }
}
