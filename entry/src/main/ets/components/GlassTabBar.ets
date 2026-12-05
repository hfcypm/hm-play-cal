import { curves } from '@kit.ArkUI';
import { Dimens } from '../common/Dimens';
import { TabItem } from '../common/PlayTabConfig';
import { ThemePalette } from '../common/ThemeManager';
import { KEY_PALETTE_EPOCH, KEY_THEME_IS_DARK } from '../common/AppStorageKeys';

/**
 * 液态玻璃悬浮胶囊底栏（iOS 26 Liquid Glass 风格近似实现，项目唯一公共底栏）：
 * - 悬浮玻璃壳：磨砂（COMPONENT_REGULAR 背景模糊，内容从栏下穿过被虚化）
 *   + 顶部透镜高光描边 + 深色投影浮层，圆角胶囊不贴边
 * - 液态滑块：选中指示器以 springMotion 弹簧平移，切换瞬间横向拉伸/纵向压扁
 *   （果冻形变 1.22/0.84 → 延迟 110ms 弹回 1.0），具"流体"质感；滑块自带
 *   纵向渐变玻璃体 + 顶部白色高光带（透镜感）+ 发光描边 + 投影
 * - 随底层内容适配：玻璃壳/滑块配色经 ThemePalette + isDark 派生，
 *   暗色下整体降亮、描边提亮（静态近似；真正的逐像素折射/随内容取色超出 ArkUI 能力，见 README 已知限制）
 * - 滚动收缩：输入 collapsed（由 common/TabBarCollapse 总线驱动）后，
 *   栏高 60→46、内边距 6→4、滑块 48→38，文字渐隐，全部走弹簧过渡
 * - 共用方式：传 tabs（TabItem[]，play_tabs.json 驱动）+ index + onSelect 回调 + collapsed 即可，
 *   PlayHM（唯一 @Entry 主页）已接入；二级页/新壳层可直接复用
 *
 * 动画职责：@Prop index 的 @Watch 统一接管弹簧平移与果冻回弹，
 * 父组件只改 index，不关心动画；Tabs 内容页切换动画归外层控制，互不打架
 * （内容 300ms 普通曲线 / 底栏弹簧，同 iOS 语义分离）。
 */
@Component
export struct GlassTabBar {
  //页签配置（rawfile/play_tabs.json 驱动的 TabItem：icon/title/page）
  @Prop tabs: TabItem[] = [];
  //当前选中索引：父组件改它即触发 @Watch → 弹簧滑块
  @Prop @Watch('onIndexWatch') index: number = 0;
  //收缩态：滚动上划时压缩栏高并渐隐文字（common/TabBarCollapse 总线驱动）
  @Prop @Watch('onCollapsedWatch') collapsed: boolean = false;
  //点击页签回调；不传则点击无效（纯展示场景）
  onSelect?: (index: number) => void;

  //主题订阅：玻璃壳/滑块配色随深浅切换
  @StorageProp(KEY_THEME_IS_DARK) isDark: boolean = false;
  //主题/皮肤发布计数（pal() 渲染依赖锚点）
  @StorageProp(KEY_PALETTE_EPOCH) paletteEpoch: number = 0;

  //栏宽实测（onAreaChange 回填）：槽位宽 = (栏宽 - 2×内边距) / tab 数，自适应任意屏宽
  @State barWidth: number = 0;
  //滑块索引：与 index 分离——弹簧动画只驱动它（不污染 Tabs 的 index）
  @State pillIndex: number = 0;
  //果冻形变系数：1 = 原形；横向拉伸 >1 时纵向压扁 <1（体积视觉近似守恒），每次切换拉伸后弹回
  @State jellyX: number = 1.0;
  @State jellyY: number = 1.0;
  //文字不透明度（收缩时渐隐）
  @State labelOpacity: number = 1.0;
  //按压下沉页签（-1 = 无）：按下即缩，抬起/取消复位（零动画成本的触觉反馈）
  @State pressIndex: number = -1;
  //收缩动画用数值态：高度/内边距/滑块高全部弹簧过渡
  @State barHeightAnim: number = Dimens.BOTTOM_BAR_HEIGHT;
  @State barPadAnim: number = Dimens.BOTTOM_BAR_PADDING;
  @State pillHeightAnim: number = Dimens.PILL_HEIGHT;

  aboutToAppear(): void {
    this.pillIndex = this.index;
    this.applyCollapsedInstant();
  }

  private pal(): ThemePalette {
    //读取发布计数建立渲染依赖：主题/皮肤切换发布后（epoch+1）本组件重新取色
    const revision: number = this.paletteEpoch;
    return revision >= 0 && this.isDark ? ThemePalette.dark() : ThemePalette.light();
  }

  //滑块槽位宽：首次布局前栏宽=0 → 滑块宽 0（不参与首帧动画）；tabs 未就绪同理
  private slotWidth(): number {
    if (this.tabs.length === 0) {
      return 0;
    }
    return Math.max((this.barWidth - 2 * this.barPadAnim) / this.tabs.length, 0);
  }

  //液态玻璃壳的发光描边：暗色亮边提微、亮色白边压低，模拟透镜轮廓光
  private rimColor(): string {
    return this.isDark ? 'rgba(255,255,255,0.16)' : 'rgba(255,255,255,0.7)';
  }

  private barShadowColor(): string {
    return this.isDark ? 'rgba(0,0,0,0.55)' : 'rgba(46,62,92,0.25)';
  }

  private pillBodyColors(): Array<[string, number]> {
    //滑块纵向渐变：顶部亮、中段收、底部回升——玻璃厚度方向的光强分布
    if (this.isDark) {
      return [
        ['rgba(255,255,255,0.17)', 0.0],
        ['rgba(255,255,255,0.08)', 0.45],
        ['rgba(255,255,255,0.14)', 1.0]
      ];
    }
    return [
      ['rgba(255,255,255,0.95)', 0.0],
      ['rgba(233,239,248,0.72)', 0.45],
      ['rgba(255,255,255,0.88)', 1.0]
    ];
  }

  private pillSheenColors(): Array<[string, number]> {
    //滑块顶部高光带：水平方向 透明→白→透明 的透镜反光
    const core: string = this.isDark ? 'rgba(255,255,255,0.35)' : 'rgba(255,255,255,0.9)';
    return [
      ['rgba(255,255,255,0.0)', 0.0],
      [core, 0.5],
      ['rgba(255,255,255,0.0)', 1.0]
    ];
  }

  //索引变化 → 弹簧平移 + 果冻回弹（一次性形变：拉伸压扁后延迟弹回）
  private onIndexWatch(): void {
    if (this.index === this.pillIndex) {
      return;
    }
    this.getUIContext().animateTo({ curve: curves.springMotion(0.3, 0.6) }, () => {
      this.pillIndex = this.index;
    });
    this.getUIContext().animateTo({ curve: curves.springMotion(0.25, 0.5), duration: 120 }, () => {
      this.jellyX = 1.22;
      this.jellyY = 0.84;
    });
    this.getUIContext().animateTo({ curve: curves.springMotion(0.42, 0.62), delay: 110 }, () => {
      this.jellyX = 1.0;
      this.jellyY = 1.0;
    });
  }

  //收缩状态变化 → 栏高/内边距/滑块高/文字透明度弹簧过渡
  private onCollapsedWatch(): void {
    this.applyCollapsedAnimated();
  }

  private applyCollapsedInstant(): void {
    this.barHeightAnim = this.collapsed ? Dimens.COLLAPSED_BAR_HEIGHT : Dimens.BOTTOM_BAR_HEIGHT;
    this.barPadAnim = this.collapsed ? Dimens.COLLAPSED_BAR_PADDING : Dimens.BOTTOM_BAR_PADDING;
    this.pillHeightAnim = this.barHeightAnim - 2 * this.barPadAnim;
    this.labelOpacity = this.collapsed ? 0.0 : 1.0;
  }

  private applyCollapsedAnimated(): void {
    this.getUIContext().animateTo({ curve: curves.springMotion(0.3, 0.62), duration: 340 }, () => {
      this.barHeightAnim = this.collapsed ? Dimens.COLLAPSED_BAR_HEIGHT : Dimens.BOTTOM_BAR_HEIGHT;
      this.barPadAnim = this.collapsed ? Dimens.COLLAPSED_BAR_PADDING : Dimens.BOTTOM_BAR_PADDING;
      this.pillHeightAnim = this.barHeightAnim - 2 * this.barPadAnim;
      this.labelOpacity = this.collapsed ? 0.0 : 1.0;
    });
  }

  build() {
    //外层收边距：内容宽 = 屏宽 - 40；胶囊在内 100% 铺满
    Column() {
      //液态玻璃壳：磨砂 + 发光描边 + 悬浮投影，内容从栏下穿过被虚化
      Stack({ alignContent: Alignment.Start }) {
        //液态滑块：玻璃体 + 透镜高光带，弹簧平移 + 果冻形变
        Stack({ alignContent: Alignment.Top }) {
          Column()
            .width('100%')
            .height('100%')
            .borderRadius(this.pillHeightAnim / 2)
            .linearGradient({ angle: 90, colors: this.pillBodyColors() });
          //顶部透镜高光：水平渐变的白色反光带（贴边、左右收尖）
          Column()
            .height(1.2)
            .width('56%')
            .margin({ top: 1.5 })
            .borderRadius(0.6)
            .linearGradient({ angle: 0, colors: this.pillSheenColors() });
        }
        .width(this.slotWidth())
        .height(this.pillHeightAnim)
        .borderRadius(this.pillHeightAnim / 2)
        .border({ width: 0.5, color: this.rimColor() })
        .shadow({
          radius: 14,
          color: this.isDark ? 'rgba(0,0,0,0.5)' : 'rgba(40,55,85,0.22)',
          offsetY: 3
        })
        .translate({ x: this.pillIndex * this.slotWidth() })
        .scale({ x: this.jellyX, y: this.jellyY })

        //图标+文字层：等宽槽位（layoutWeight 均分），槽位宽与滑块天然一致
        Row() {
          ForEach(this.tabs, (item: TabItem, index: number) => {
            Column({ space: 3 }) {
              Image(item.icon)
                .width(this.collapsed ? 22 : 20)
                .height(this.collapsed ? 22 : 20)
                .fillColor(this.pillIndex === index ? this.pal().accent : this.pal().idle)
                .scale(this.pillIndex === index ? { x: 1.12, y: 1.12 } : { x: 1.0, y: 1.0 })
                .opacity(this.pressIndex === index ? 0.6 : 1.0);
              if (!this.collapsed) {
                Text(item.title)
                  .fontSize(10)
                  .fontWeight(this.pillIndex === index ? FontWeight.Medium : FontWeight.Normal)
                  .fontColor(this.pillIndex === index ? this.pal().accent : this.pal().idle)
                  .opacity(this.labelOpacity);
              }
            }
            .layoutWeight(1)
            .height(this.pillHeightAnim)
            .justifyContent(FlexAlign.Center)
            .scale(this.pressIndex === index ? { x: 0.88, y: 0.88 } : { x: 1.0, y: 1.0 })
            .onTouch((event: TouchEvent) => {
              //触摸下沉：按下缩 0.88 + 图标变淡，抬起/取消复位
              if (event.type === TouchType.Down) {
                this.pressIndex = index;
              } else if (event.type === TouchType.Up || event.type === TouchType.Cancel) {
                this.pressIndex = -1;
              }
            })
            .onClick(() => {
              if (this.onSelect) {
                this.onSelect(index);
              }
            });
          }, (item: TabItem, index: number) => `${item.page}_${index}`);
        }
        .width('100%');
      }
      .width('100%')
      .height(this.barHeightAnim)
      .padding(this.barPadAnim)
      .borderRadius(this.barHeightAnim / 2)
      //磨砂：提高壳体不透明度让磨砂主导（theme 侧 barBg 已是 rgba）
      .backgroundColor(this.pal().barBg)
      .backgroundBlurStyle(BlurStyle.COMPONENT_REGULAR)
      .border({ width: 0.75, color: this.rimColor() })
      .shadow({ radius: 24, color: this.barShadowColor(), offsetY: 10 })
      //首帧实测栏宽回填：槽位宽 = (栏宽 - 2×内边距) / tab 数
      .onAreaChange((_oldValue: Area, newValue: Area) => {
        this.barWidth = newValue.width as number;
      });
    }
    .width('100%')
    .padding({ left: 20, right: 20, bottom: Dimens.BOTTOM_BAR_MARGIN_BOTTOM });
  }
}
