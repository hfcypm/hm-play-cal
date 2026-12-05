import { ProjectTab } from '../data/project/ProjectTab';
import { ProjectItem } from '../data/project/ProjectItem';
import { ProjectViewModel } from '../viewmodel/ProjectViewModel';
import { WebDetailParam } from './WebDetail';
import { Routes } from '../common/Routes';
import { tabBarCollapse, TabBarCollapse } from '../common/TabBarCollapse';
import { ThemeManager, ThemePalette } from '../common/ThemeManager';
import { ListLoadingView, ListErrorView, ListLoadFooter, ListBottomSpacer }
  from '../components/ListStateViews';

import { KEY_PALETTE_EPOCH, KEY_THEME_IS_DARK } from '../common/AppStorageKeys';
/**
 * 项目页：上方分类 tabs + 对应分类项目列表
 * Project：页面壳——持有 VM、生命周期触发，转发导航栈
 * ProjectTabBar：横向可滚胶囊 tabs，点击即切分类刷新列表，并把选中项滚到条中央（后续 tabs 自动露出）
 * ProjectContentView：Refresh + List + LazyForEach 主体（状态视图/footer 用公共组件）
 * ProjectItemView：项目卡片（封面图 + 标题/摘要/作者行），点击 → WebDetail
 * 架构同首页：Repository（无状态分页）→ @Observed VM（IDataSource）→ @ObjectLink View
 */
@Component
export struct Project {
  @State vm: ProjectViewModel = new ProjectViewModel();
  //导航栈由 PlayHM 传入：卡片点击 push 详情页
  navPathStack: NavPathStack = new NavPathStack();
  //主题订阅：页面渐变随深浅色切换
  @StorageProp(KEY_THEME_IS_DARK) isDark: boolean = false;
  //主题/皮肤发布计数：ThemeManager 每次切换递增；pal() 读取作渲染依赖锚点，
  //保证切皮肤（深浅不变）时本组件也即时重着色
  @StorageProp(KEY_PALETTE_EPOCH) paletteEpoch: number = 0;

  aboutToAppear(): void {
    this.vm.loadTabs();
  }

  build() {
    Column() {
      ProjectTabBar({ vm: this.vm });
      ProjectContentView({ vm: this.vm, navPathStack: this.navPathStack });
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
 * 分类 tabs：横向 List + 胶囊按钮，数量多时可滚动
 * 选中态 = 亮白玻璃 + 深字加粗，未选中 = 半透明白 + 灰字；250ms 属性动画过渡
 * 点击 tab 后 scrollToIndex 把选中项滚动到条中央：
 * 点到屏幕上最后一个可见 tab 时整条自动左滑，后续 tabs 自动露出
 */
@Component
struct ProjectTabBar {
  @ObjectLink vm: ProjectViewModel;
  //tab 条滚动控制器：驱动选中项滚到中央
  scroller: Scroller = new Scroller();
  //主题订阅：胶囊配色随深浅色切换
  @StorageProp(KEY_THEME_IS_DARK) isDark: boolean = false;
  //主题/皮肤发布计数：ThemeManager 每次切换递增；pal() 读取作渲染依赖锚点，
  //保证切皮肤（深浅不变）时本组件也即时重着色
  @StorageProp(KEY_PALETTE_EPOCH) paletteEpoch: number = 0;

  build() {
    List({ space: 8, scroller: this.scroller }) {
      ForEach(this.vm.tabs, (tab: ProjectTab, index: number) => {
        ListItem() {
          Text(tab.name)
            .fontSize(13)
            .fontWeight(this.vm.selectedCid === tab.id ? FontWeight.Medium : FontWeight.Normal)
            .fontColor(this.vm.selectedCid === tab.id ? this.pal().textPrimary : this.pal().textSecondary)
            .padding({ left: 14, right: 14, top: 7, bottom: 7 })
            .borderRadius(16)
            .backgroundColor(this.vm.selectedCid === tab.id ? this.pal().pillBg : this.pal().cardBg)
            .animation({ duration: 250, curve: Curve.EaseOut })
            .onClick(() => {
              //点击 tab → 切分类刷新列表（同分类重点击同样重新拉取）
              this.vm.selectTab(tab.id);
              //选中项滚到条中央：点最后一个可见 tab 时整条左滑露出后续；
              //居中目标越界（最前/最后几个）由框架钳位，不产生空转位移
              this.scroller.scrollToIndex(index, true, ScrollAlign.CENTER);
            });
        }
      }, (tab: ProjectTab) => tab.id.toString());
    }
    .listDirection(Axis.Horizontal)
    .scrollBar(BarState.Off)
    .edgeEffect(EdgeEffect.Spring)
    .width('100%')
    //显式定高：List 未设尺寸时默认铺满父容器（Scroll 是收缩内容），
    //不定高会把下方 layoutWeight(1) 的内容区挤成 0 高——列表因此整片消失
    .height(50)
    .padding({ left: 12, right: 12, top: 8, bottom: 8 });
  }

  pal(): ThemePalette {
    //读取发布计数建立渲染依赖：主题/皮肤切换发布后（epoch+1）本组件重新取色
    const revision: number = this.paletteEpoch;
    return revision >= 0 && this.isDark ? ThemePalette.dark() : ThemePalette.light();
  }
}

/**
 * 内容区：下拉刷新 + 列表主体
 * 列表空且无错误 → 首次/切分类 loading；列表空且有错误 → 错误态可重试（公共组件）
 */
@Component
struct ProjectContentView {
  @ObjectLink vm: ProjectViewModel;
  //导航栈：项目卡片点击 push WebDetail
  navPathStack: NavPathStack = new NavPathStack();
  //Refresh 转圈开关：$$ 双向绑给 Refresh，refresh 完成后置 false 收起
  @State isRefreshing: boolean = false;

  build() {
    Column() {
      if (this.vm.items.length === 0 && this.vm.errorMsg !== '') {
        ListErrorView({
          errorMsg: this.vm.errorMsg,
          onRetry: () => {
            //分类都没拉到 → 重拉 tabs；分类在 → 只刷列表
            if (this.vm.tabs.length === 0) {
              this.vm.loadTabs();
            } else {
              this.vm.refresh();
            }
          }
        });
      } else {
        Refresh({ refreshing: $$this.isRefreshing }) {
          if (this.vm.items.length === 0) {
            ListLoadingView();
          } else {
            List({ space: 8 }) {
              LazyForEach(this.vm, (item: ProjectItem) => {
                ListItem() {
                  //项目卡片点击 → Web 详情页：带链接 + 标题
                  ProjectItemView({ item: item })
                    .onClick(() => {
                      this.navPathStack.pushPath({
                        name: Routes.WEB_DETAIL,
                        param: new WebDetailParam(item.link, item.title)
                      });
                    });
                };
              }, (item: ProjectItem) => item.id.toString());

              //footer 三态槽位（加载中/到底/空置）+ 底部留白：公共组件，槽位高度恒定不产生插入位移
              ListItem() {
                ListLoadFooter({ loadingMore: this.vm.loadingMore, hasMore: this.vm.hasMore });
              };

              ListItem() {
                ListBottomSpacer();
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
            })
            //首条滑出视口即收缩底栏，回到顶部展开
            .onScrollIndex((start: number) => {
              tabBarCollapse.report(start > 0 ? TabBarCollapse.COLLAPSE_OFFSET + 1 : 0);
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
}

/**
 * 项目卡片：左封面图（envelopePic）+ 右侧标题/摘要/作者行
 * @ObjectLink 观察 ProjectItem，为后续行内状态变化预留
 */
@Component
struct ProjectItemView {
  @ObjectLink item: ProjectItem;
  //主题订阅：卡片配色/文字色随深浅色切换
  @StorageProp(KEY_THEME_IS_DARK) isDark: boolean = false;
  //主题/皮肤发布计数：ThemeManager 每次切换递增；pal() 读取作渲染依赖锚点，
  //保证切皮肤（深浅不变）时本组件也即时重着色
  @StorageProp(KEY_PALETTE_EPOCH) paletteEpoch: number = 0;

  build() {
    Row({ space: 10 }) {
      Image(this.item.cover)
        .width(96)
        .height(72)
        .borderRadius(10)
        .objectFit(ImageFit.Cover)
        //加载期占位图：弱网不闪底色
        .alt($r('app.media.img_placeholder'))
        .backgroundColor(this.isDark ? 'rgba(255,255,255,0.08)' : '#E8ECF2');
      Column({ space: 5 }) {
        Text(this.item.title)
          .fontSize(14)
          .fontWeight(FontWeight.Medium)
          .fontColor(this.pal().textPrimary)
          .maxLines(2)
          .textOverflow({ overflow: TextOverflow.Ellipsis })
          .width('100%');
        Text(this.item.desc)
          .fontSize(12)
          .fontColor(this.pal().textSecondary)
          .maxLines(2)
          .textOverflow({ overflow: TextOverflow.Ellipsis })
          .width('100%');
        Row({ space: 8 }) {
          Text(this.item.author)
            .fontSize(11)
            .fontColor(this.pal().textTertiary)
            .layoutWeight(1)
            .maxLines(1)
            .textOverflow({ overflow: TextOverflow.Ellipsis });
          Text(this.item.time)
            .fontSize(11)
            .fontColor(this.pal().textTertiary);
        }
        .width('100%');
      }
      .layoutWeight(1)
      .alignItems(HorizontalAlign.Start);
    }
    .alignItems(VerticalAlign.Top)
    .padding(12)
    //奶白玻璃卡片：去掉磨砂（静态渐变背景上无视觉收益），省掉滚动时每卡每帧高斯采样
    .borderRadius(16)
    .backgroundColor(this.pal().cardBg)
    .border({ width: 0.5, color: this.pal().cardBorder })
    .shadow({ radius: 10, color: this.pal().cardShadow, offsetY: 4 })
    .margin({ left: 12, right: 12 });
  }

  pal(): ThemePalette {
    //读取发布计数建立渲染依赖：主题/皮肤切换发布后（epoch+1）本组件重新取色
    const revision: number = this.paletteEpoch;
    return revision >= 0 && this.isDark ? ThemePalette.dark() : ThemePalette.light();
  }
}
