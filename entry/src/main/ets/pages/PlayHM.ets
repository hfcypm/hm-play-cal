import { HomePage } from '../play/HomePage';
import { Mine } from '../play/Mine';
import { Project } from '../play/Project';
import { System } from '../play/System';
import { curves, mediaquery } from '@kit.ArkUI';
import { common } from '@kit.AbilityKit';
import { setStatusBar } from '../common/StatusBarUtil';
import { Dimens } from '../common/Dimens';
import { TabItem, loadPlayTabs } from '../common/PlayTabConfig';
import { ThemeManager, ThemePalette } from '../common/ThemeManager';

import { KEY_PALETTE_EPOCH, KEY_THEME_IS_DARK } from '../common/AppStorageKeys';
@Entry
@Component
struct PlayHM {
  //主页导航栈：后续从 tab 页 push 二级页面（文章详情等）复用它
  navPathStack: NavPathStack = new NavPathStack();
  //当前选中的页签：驱动 Tabs 内容切换（普通动画，不套弹簧）
  @State selectIndex: number = 0;
  //滑块/图标高亮索引：与 selectIndex 分离，专供弹簧动画（内容切换不过冲）
  @State pillIndex: number = 0;
  //底栏实测宽度：首次布局经 onAreaChange 回填，驱动滑块槽位宽随屏自适应
  @State barWidth: number = 0;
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
          this.getUIContext().animateTo({ curve: curves.springMotion(0.3, 0.6) }, () => {
            this.pillIndex = targetIndex;
          });
        })
        //兜底：animationDuration 为 0 时 onAnimationStart 不触发，直接同步两个索引
        .onChange((index: number) => {
          this.selectIndex = index;
          this.pillIndex = index;
        });

        //悬浮胶囊底栏：圆角磨玻璃、整体悬浮于页面底部（不贴边），内容从栏下穿过被虚化
        this.BottomBarBuild();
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

  //iOS 风悬浮胶囊底栏：距屏左右各 20、距底 12 悬浮；滑块随 selectIndex 弹簧滑动
  @Builder
  BottomBarBuild() {
    //外层收边距：内容宽 = 屏宽 - 40；胶囊在内 100% 铺满，宽度随屏自适应
    Column() {
      Stack({ alignContent: Alignment.Start }) {
        //选择滑块：亮玻璃胶囊叠底层，宽 = 单槽位宽（栏宽经 onAreaChange 实测回填）
        //pillIndex 单独走弹簧：滑块滑动带回弹，内容页切换不受影响保持普通动画
        Column()
          .width(this.slotWidth())
          .height(Dimens.PILL_HEIGHT)
          .borderRadius(Dimens.PILL_HEIGHT / 2)
          .backgroundColor(this.pal().pillBg)
          .shadow({ radius: 8, color: this.pal().pillShadow, offsetY: 2 })
          .translate({ x: this.pillIndex * this.slotWidth() });
        //图标+文字层：等宽槽位（layoutWeight 均分），与滑块槽位宽天然一致
        Row() {
          ForEach(this.tabs, (item: TabItem, index: number) => {
            Column({ space: 2 }) {
              Image(item.icon)
                .width(20)
                .height(20)
                .fillColor(this.pillIndex === index ? this.pal().accent : this.pal().idle)
                .scale(this.pillIndex === index ? { x: 1.1, y: 1.1 } : { x: 1, y: 1 });
              Text(item.title)
                .fontSize(10)
                .fontColor(this.pillIndex === index ? this.pal().accent : this.pal().idle);
            }
            .layoutWeight(1)
            .height(48)
            .justifyContent(FlexAlign.Center)
            .onClick(() => {
              //只改 selectIndex：内容用 Tabs 默认动画普通切换；
              //pillIndex 由 onAnimationStart 统一接管弹簧更新，点击不重复驱动
              this.selectIndex = index;
            });
          }, (item: TabItem, index: number) => `${item.page}_${index}`);
        }
        .width('100%')
      }
      .width('100%')
      .height(Dimens.BOTTOM_BAR_HEIGHT)
      .padding(Dimens.BOTTOM_BAR_PADDING)
      .borderRadius(Dimens.BOTTOM_BAR_HEIGHT / 2)
      //胶囊磨玻璃：提高壳体不透明度让磨砂层主导，避免页面底色透进来重叠；
      //内容从栏下穿过仍被 COMPONENT_REGULAR 模糊虚化，只剩朦胧轮廓
      .backgroundColor(this.pal().barBg)
      .backgroundBlurStyle(BlurStyle.COMPONENT_REGULAR)
      .border({ width: 0.5, color: this.pal().barBorder })
      .shadow({ radius: 20, color: this.pal().barShadow, offsetY: -4 })
      //首帧实测栏宽回填：槽位宽 = (栏宽 - 左右内边距) / tab 数，任意屏宽自适应
      .onAreaChange((_oldValue: Area, newValue: Area) => {
        this.barWidth = newValue.width as number;
      });
    }
    .width('100%')
    .padding({ left: 20, right: 20, bottom: Dimens.BOTTOM_BAR_MARGIN_BOTTOM });
  }

  //滑块槽位宽：首次布局前 barWidth=0，滑块宽 0 不可见（不参与首帧动画）；
  //tabs 配置未就绪时同样返回 0，避免除零产生 Infinity 宽
  slotWidth(): number {
    if (this.tabs.length === 0) {
      return 0;
    }
    return Math.max((this.barWidth - 2 * Dimens.BOTTOM_BAR_PADDING) / this.tabs.length, 0);
  }

  pal(): ThemePalette {
    //读取发布计数建立渲染依赖：主题/皮肤切换发布后（epoch+1）本组件重新取色
    const revision: number = this.paletteEpoch;
    return revision >= 0 && this.isDark ? ThemePalette.dark() : ThemePalette.light();
  }
}
