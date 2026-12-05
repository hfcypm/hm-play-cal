import { HomePage } from '../play/HomePage';
import { Mine } from '../play/Mine';
import { Project } from '../play/Project';
import { System } from '../play/System';
import { mediaquery } from '@kit.ArkUI';
import { common } from '@kit.AbilityKit';
import { setStatusBar } from '../common/StatusBarUtil';
import { TabItem, loadPlayTabs } from '../common/PlayTabConfig';
import { GlassTabBar } from '../components/GlassTabBar';
import { tabBarCollapse } from '../common/TabBarCollapse';
import { ThemeManager, ThemePalette } from '../common/ThemeManager';

import { KEY_PALETTE_EPOCH, KEY_THEME_IS_DARK } from '../common/AppStorageKeys';
@Entry
@Component
struct PlayHM {
  //主页导航栈：后续从 tab 页 push 二级页面（文章详情等）复用它
  navPathStack: NavPathStack = new NavPathStack();
  //当前选中的页签：驱动 Tabs 内容切换（普通动画，不套弹簧）
  @State selectIndex: number = 0;
  //底栏收缩态：各 tab 页滚动经 TabBarCollapse 总线上报，驱动 GlassTabBar 收缩/展开
  @State tabBarCollapsed: boolean = false;
  //页签配置：resources/rawfile/play_tabs.json 驱动（标题/图标/顺序/页面键），
  //图标名经 PlayTabConfig 的 $r 注册表映射（矢量渲染 + fillColor 染色），
  //标题经 TAB_TITLES 注册表映射为多语言字符串资源（base 中文 / en_US 英文）；
  //新增页签：json 加一条 + media 放一个 SVG + 两个注册表加一行 + TabPageBuild 加一个分支
  @State tabs: TabItem[] = [];
  //主题订阅：深浅色切换时底栏调色板 + 状态栏同步刷新
  @StorageProp(KEY_THEME_IS_DARK) @Watch('onThemeChange') isDark: boolean = false;
  //主题/皮肤发布计数：切皮肤深浅不变时 themeIsDark 不动，@Watch 驱动状态栏跟随新调色板刷新
  @StorageProp(KEY_PALETTE_EPOCH) @Watch('onPaletteChange') paletteEpoch: number = 0;
  //系统深色监听（跟随系统模式喂 ThemeManager）
  darkListener: mediaquery.MediaQueryListener | null = null;

  aboutToAppear(): void {
    //主页基准样式：随主题设置状态栏底色/内容色
    setStatusBar(this.getUIContext(), this.pal().statusBarBg, this.pal().statusBarContent);
    //页签配置同步加载：rawfile 本地小文件 + 按名取描述符，耗时极低，首帧前就绪
    const context: common.Context | undefined = this.getUIContext().getHostContext();
    if (context) {
      this.tabs = loadPlayTabs(context);
    }
    //系统深色监听：跟随系统模式下深浅切换实时喂 ThemeManager 重算 isDark
    this.darkListener = mediaquery.matchMediaSync('(prefers-color-scheme: dark)');
    this.darkListener.on('change', (result: mediaquery.MediaQueryResult) => {
      ThemeManager.onSystemDarkChange(result.matches);
    });
    ThemeManager.onSystemDarkChange(this.darkListener.matches);
    //订阅收缩总线：页面滚动上报 → 驱动底栏收缩/展开（aboutToAppear 必须配 aboutToDisappear 退订）
    tabBarCollapse.subscribe(this.collapseListener);
  }

  //收缩总线监听器：稳定引用供 subscribe/unsubscribe 配对
  private collapseListener: (collapsed: boolean) => void = (collapsed: boolean): void => {
    this.tabBarCollapsed = collapsed;
  };

  aboutToDisappear(): void {
    tabBarCollapse.unsubscribe(this.collapseListener);
  }

  //主题切换回调：状态栏跟随新调色板刷新（页面调色板经 @StorageProp 自动刷新）
  onThemeChange(): void {
    setStatusBar(this.getUIContext(), this.pal().statusBarBg, this.pal().statusBarContent);
  }

  //皮肤/主题发布回调：与 onThemeChange 同动作（状态栏跟随生效调色板，含皮肤 statusBarBg 跟随）
  onPaletteChange(): void {
    setStatusBar(this.getUIContext(), this.pal().statusBarBg, this.pal().statusBarContent);
  }

  build() {
    //app 主页架构：Navigation 根容器 + Stack（内容层 + 悬浮毛玻璃底栏）
    Navigation(this.navPathStack) {
      Stack({ alignContent: Alignment.Bottom }) {
        //内容层：Tabs 满幅，内置 bar 隐藏（barHeight 0），内容从悬浮底栏下方穿过被虚化
        Tabs({ barPosition: BarPosition.End, index: this.selectIndex }) {
          ForEach(this.tabs, (item: TabItem, index: number) => {
            TabContent() {
              this.TabPageBuild(index);
            };
          }, (item: TabItem, index: number) => `${item.page}_${index}`);
        }
        .height('100%')
        //内置 bar 彻底移除（高度归零），TabContent 满幅，内容从悬浮底栏下方穿过被虚化
        .barHeight(0)
        .animationDuration(300)
        //滑动切换：内容跟手走 Tabs 自带动画（普通曲线）；弹簧只给底栏滑块/图标
        .onAnimationStart((index: number, targetIndex: number, extraInfo: TabsAnimationEvent) => {
          this.selectIndex = targetIndex;
          //切页复位底栏展开（bus 与 prop 一致化，避免边缘触发状态漂移）
          this.tabBarCollapsed = false;
          tabBarCollapse.reset();
        })
        //兜底：animationDuration 为 0 时 onAnimationStart 不触发，直接同步索引并复位收缩态
        .onChange((index: number) => {
          this.selectIndex = index;
          this.tabBarCollapsed = false;
          tabBarCollapse.reset();
        });

        //悬浮液态玻璃底栏：共用组件（磨砂 + 透镜滑块 + 弹簧果冻 + 滚动收缩）
        GlassTabBar({
          tabs: this.tabs,
          index: this.selectIndex,
          collapsed: this.tabBarCollapsed,
          onSelect: (index: number): void => this.onTabSelected(index)
        });
      }
      .height('100%')
      .width('100%');
    }
    .height('100%')
    .width('100%')
    //主页用不到 Navigation 的标题栏，隐藏其默认占位（hideTitleBar 默认 false）
    .hideTitleBar(true)
    .mode(NavigationMode.Stack);
  }

  //页签内容：按配置 page 键分发到对应页面组件（平级切换，不走路由）
  @Builder
  TabPageBuild(index: number) {
    if (this.tabPage(index) === 'home') {
      HomePage({ navPathStack: this.navPathStack });
    } else if (this.tabPage(index) === 'project') {
      Project({ navPathStack: this.navPathStack });
    } else if (this.tabPage(index) === 'system') {
      System({ navPathStack: this.navPathStack });
    } else if (this.tabPage(index) === 'mine') {
      //登录态由 UserManager 经 AppStorage 发布，Mine 页 @StorageProp 自行订阅，无需传引用
      Mine({ navPathStack: this.navPathStack });
    }
  }

  //取第 index 个页签的页面分发键（对应 play_tabs.json 的 page 字段），越界返回空串
  tabPage(index: number): string {
    if (index >= 0 && index < this.tabs.length) {
      return this.tabs[index].page;
    }
    return '';
  }

  //页签选择：点击底栏槽位或 Tabs 滑动统一改 selectIndex；GlassTabBar 经 @Watch 弹簧接管
  onTabSelected(index: number): void {
    this.selectIndex = index;
  }

  pal(): ThemePalette {
    //读取发布计数建立渲染依赖：主题/皮肤切换发布后（epoch+1）本组件重新取色
    const revision: number = this.paletteEpoch;
    return revision >= 0 && this.isDark ? ThemePalette.dark() : ThemePalette.light();
  }
}
