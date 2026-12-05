import { TreeChapter } from '../data/tree/TreeChapter';
import { TreeViewModel } from '../viewmodel/TreeViewModel';
import { TreeDetailParam } from './TreeDetail';
import { Routes } from '../common/Routes';
import { ThemeManager, ThemePalette } from '../common/ThemeManager';
import { ListLoadingView, ListErrorView } from '../components/ListStateViews';
import { Dimens } from '../common/Dimens';
import { tabBarCollapse, TabBarCollapse } from '../common/TabBarCollapse';

import { KEY_PALETTE_EPOCH, KEY_THEME_IS_DARK } from '../common/AppStorageKeys';
/**
 * 体系页（体系 tab）：一级分类黑板报宫格
 * System：页面壳——持有 VM、生命周期触发，转发导航栈给内容视图
 * TreeGridView：Refresh + Grid 两列宫格，下拉刷新；体系接口无分页，一次全量加载
 * TreeChapterCard：黑板报分类卡（目录名 + 二级数量大字 + 二级目录名串联），点击 → TreeDetail
 * 架构同首页/项目：Repository → @Observed VM → @ObjectLink View
 */
@Component
export struct System {
  @State vm: TreeViewModel = new TreeViewModel();
  //导航栈由 PlayHM 传入：卡片点击 push 体系详情页
  navPathStack: NavPathStack = new NavPathStack();
  //主题订阅：页面渐变/标题配色随深浅色切换
  @StorageProp(KEY_THEME_IS_DARK) isDark: boolean = false;
  //主题/皮肤发布计数：ThemeManager 每次切换递增；pal() 读取作渲染依赖锚点，
  //保证切皮肤（深浅不变）时本组件也即时重着色
  @StorageProp(KEY_PALETTE_EPOCH) paletteEpoch: number = 0;

  aboutToAppear(): void {
    this.vm.load();
  }

  build() {
    Column() {
      //页面大标题（固定顶部不随宫格滚动，同 Mine）
      Text($r('app.string.system_title'))
        .fontSize(26)
        .fontWeight(FontWeight.Bold)
        .fontColor(this.pal().textPrimary)
        .width('100%')
        .padding({ left: 15, top: 12 });
      TreeGridView({ vm: this.vm, navPathStack: this.navPathStack });
    }
    .width('100%')
    .height('100%')
    .backgroundColor(this.pal().bgTop)
    .linearGradient({
      angle: 180,
      colors: [[this.pal().bgTop, 0.0], [this.pal().bgMid, 0.4], [this.pal().bgBottom, 1.0]]
    });
  }

  pal(): ThemePalette {
    //读取发布计数建立渲染依赖：主题/皮肤切换发布后（epoch+1）本组件重新取色
    const revision: number = this.paletteEpoch;
    return revision >= 0 && this.isDark ? ThemePalette.dark() : ThemePalette.light();
  }
}

/**
 * 宫格内容区：下拉刷新 + 两列 Grid
 * 列表空且无错误 → 首次 loading；列表空且有错误 → 错误态可重试（公共组件）
 */
@Component
struct TreeGridView {
  @ObjectLink vm: TreeViewModel;
  //导航栈：分类卡点击 push TreeDetail
  navPathStack: NavPathStack = new NavPathStack();
  //Refresh 转圈开关：$$ 双向绑给 Refresh，refresh 完成后置 false 收起
  @State isRefreshing: boolean = false;

  build() {
    Column() {
      if (this.vm.chapters.length === 0 && this.vm.errorMsg !== '') {
        ListErrorView({
          errorMsg: this.vm.errorMsg,
          onRetry: () => {
            this.vm.load();
          }
        });
      } else {
        Refresh({ refreshing: $$this.isRefreshing }) {
          if (this.vm.chapters.length === 0) {
            ListLoadingView();
          } else {
            Grid() {
              ForEach(this.vm.chapters, (chapter: TreeChapter) => {
                GridItem() {
                  TreeChapterCard({ chapter: chapter })
                    .onClick(() => {
                      this.navPathStack.pushPath({
                        name: Routes.TREE_DETAIL,
                        param: new TreeDetailParam(chapter)
                      });
                    });
                }
              }, (chapter: TreeChapter) => chapter.id.toString());

              //底部收尾留白：底栏总高 72 + 视觉间距 12（宫格版比列表版多一行间距）
              //（GridItem 无 columnSpan 属性：占一格即可，同行相邻格同为空白无视觉差异）
              GridItem() {
                Row().height(Dimens.BOTTOM_BAR_TOTAL_HEIGHT + Dimens.BOTTOM_BAR_TOP_GAP).width('100%');
              };
            }
            .columnsTemplate('1fr 1fr')
            .columnsGap(12)
            .rowsGap(12)
            .scrollBar(BarState.Off)
            .width('100%')
            .height('100%')
            //可视区外上下各预渲染一行，快滑不露白底
            .cachedCount(4)
            //Grid 自身回弹关掉，下拉手势让位给 Refresh
            .edgeEffect(EdgeEffect.None)
            //左右统一 15 收边（容器 padding，勿在卡上加 margin 叠加溢出）
            .padding({ left: 15, right: 15 })
            //首行滑出视口即收缩底栏，回到顶部展开
            .onScrollIndex((first: number) => {
              tabBarCollapse.report(first > 0 ? TabBarCollapse.COLLAPSE_OFFSET + 1 : 0);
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
    await this.vm.load();
    this.isRefreshing = false;
  }
}

/**
 * 黑板报分类卡：目录名（粗体大字）+ 右上二级数量大字（杂志目录式索引）+ 二级目录名串联
 * 卡高随内容伸缩（min 108 兜底矮卡），两列等宽由 Grid 槽位保证
 */
@Component
struct TreeChapterCard {
  //分类数据：ForEach 创建时注入，之后只读（章节不可变，普通成员即可）
  chapter: TreeChapter = new TreeChapter(-1, '', []);
  //主题订阅：卡片配色/文字色随深浅色切换
  @StorageProp(KEY_THEME_IS_DARK) isDark: boolean = false;
  //主题/皮肤发布计数：ThemeManager 每次切换递增；pal() 读取作渲染依赖锚点，
  //保证切皮肤（深浅不变）时本组件也即时重着色
  @StorageProp(KEY_PALETTE_EPOCH) paletteEpoch: number = 0;

  build() {
    Column({ space: 10 }) {
      Row() {
        Text(this.chapter.name)
          .fontSize(16)
          .fontWeight(FontWeight.Bold)
          .fontColor(this.pal().textPrimary)
          .maxLines(2)
          .textOverflow({ overflow: TextOverflow.Ellipsis })
          .layoutWeight(1);
        //二级数量大字：黑板报右上角索引数字
        Text(`${this.chapter.sections.length}`)
          .fontSize(24)
          .fontWeight(FontWeight.Bold)
          .fontColor(this.pal().accent)
          .margin({ left: 8 });
      }
      .width('100%')
      .alignItems(VerticalAlign.Top);

      //二级目录名串联：黑板报正文预告，最多三行截断
      Text(this.sectionNames())
        .fontSize(12)
        .fontColor(this.pal().textSecondary)
        .maxLines(3)
        .textOverflow({ overflow: TextOverflow.Ellipsis })
        .lineHeight(18)
        .width('100%');
    }
    .alignItems(HorizontalAlign.Start)
    .padding(16)
    .constraintSize({ minHeight: 108 })
    .width('100%')
    //玻璃卡三件套：半透明底 + 发丝描边 + 悬浮投影（同全 app 卡片语言）
    .borderRadius(20)
    .backgroundColor(this.pal().cardBg)
    .border({ width: 0.5, color: this.pal().cardBorder })
    .shadow({ radius: 10, color: this.pal().cardShadow, offsetY: 4 });
  }

  //二级目录名以间隔符串联（空目录返回空串，正文行自动隐藏为空白）
  sectionNames(): string {
    const names: string[] = [];
    for (const section of this.chapter.sections) {
      names.push(section.name);
    }
    return names.join(' · ');
  }

  pal(): ThemePalette {
    //读取发布计数建立渲染依赖：主题/皮肤切换发布后（epoch+1）本组件重新取色
    const revision: number = this.paletteEpoch;
    return revision >= 0 && this.isDark ? ThemePalette.dark() : ThemePalette.light();
  }
}
