import { ThemeManager, ThemePalette } from '../common/ThemeManager';
import { KEY_PALETTE_EPOCH, KEY_THEME_IS_DARK } from '../common/AppStorageKeys';

/** 节日皮肤 id → 名称文案注册表（i18n：base 中文 / en_US 英文；与 SkinConfig.SKIN_IDS 一一对应） */
const SKIN_LABELS: Record<string, Resource> = {
  'none': $r('app.string.skin_none'),
  'spring-festival': $r('app.string.skin_spring_festival'),
  'christmas': $r('app.string.skin_christmas'),
  'halloween': $r('app.string.skin_halloween'),
  'mid-autumn': $r('app.string.skin_mid_autumn'),
  'qixi': $r('app.string.skin_qixi'),
  'duanwu': $r('app.string.skin_duanwu')
};

/** 节日皮肤 id → 描述文案注册表（选择器行副文案，同 PlayTabConfig 注册表模式） */
const SKIN_DESCS: Record<string, Resource> = {
  'none': $r('app.string.skin_none_desc'),
  'spring-festival': $r('app.string.skin_spring_festival_desc'),
  'christmas': $r('app.string.skin_christmas_desc'),
  'halloween': $r('app.string.skin_halloween_desc'),
  'mid-autumn': $r('app.string.skin_mid_autumn_desc'),
  'qixi': $r('app.string.skin_qixi_desc'),
  'duanwu': $r('app.string.skin_duanwu_desc')
};

/**
 * 节日皮肤选择器卡片（「我的」页）：7 套皮肤竖排选择器，点一下全站即时切换
 * - 与 Web 端 SkinPicker 卡片同构：标题行 + 竖排行（色板 + 名称/描述 + 选中对勾）
 * - 选中态 = accent 描边 + 对勾双通道表达（不只靠颜色）
 * - 色板"预览即真实"：ThemeManager.previewPalette 以真实生效配色画迷你界面
 *   （背景渐变 + 标题条/文本行 + 卡片 + 强调色圆点），随当前深浅模式出变体
 * - 全站重着色由 ThemeManager.setSkin 发布（paletteEpoch 递增），本卡经 @StorageProp 订阅自刷新；
 *   选择意图持久化在 Preferences 'app_skin'（由 ThemeManager 收口）
 * 从 Mine.ets 抽离（该页 660+ 行，语言/主题/皮肤/退出四组设置全塞一处可维护性达上限）
 */
@Component
export struct SkinPickerCard {
  //主题订阅：色板随深浅切换预览变体
  @StorageProp(KEY_THEME_IS_DARK) isDark: boolean = false;
  //主题/皮肤发布计数：切皮肤深浅不变时凭 epoch 锚点重着色（pal() 读取建立渲染依赖）
  @StorageProp(KEY_PALETTE_EPOCH) paletteEpoch: number = 0;

  private pal(): ThemePalette {
    //读取发布计数建立渲染依赖：主题/皮肤切换发布后（epoch+1）本组件重新取色
    const revision: number = this.paletteEpoch;
    return revision >= 0 && this.isDark ? ThemePalette.dark() : ThemePalette.light();
  }

  build() {
    //选中态 = accent 描边 + 对勾双通道表达（不只靠颜色）；色板用真实配色画迷你界面
    Column() {
      //标题行：节日皮肤 + 副标题
      Row() {
        Text($r('app.string.skin_title'))
          .fontSize(15)
          .fontColor(this.pal().textPrimary);
        Blank();
        Text($r('app.string.skin_subtitle'))
          .fontSize(12)
          .fontColor(this.pal().textTertiary);
      }
      .width('100%')
      .padding({ left: 8, right: 8, top: 14, bottom: 6 });

      //皮肤行：色板 + 名称/描述 + 选中对勾（id 列表来自 SkinConfig.SKIN_IDS，'none' 固定第一）
      ForEach(ThemeManager.getSkinIds(), (skinId: string) => {
        Row({ space: 12 }) {
          this.SkinSwatch(skinId);
          Column({ space: 2 }) {
            Text(this.skinLabel(skinId))
              .fontSize(14)
              .fontWeight(ThemeManager.getSkin() === skinId ? FontWeight.Medium : FontWeight.Normal)
              .fontColor(ThemeManager.getSkin() === skinId
                ? this.pal().textPrimary : this.pal().textSecondary);
            Text(this.skinDesc(skinId))
              .fontSize(11)
              .fontColor(this.pal().textTertiary)
              .maxLines(1)
              .textOverflow({ overflow: TextOverflow.Ellipsis });
          }
          .layoutWeight(1)
          .alignItems(HorizontalAlign.Start);
          if (ThemeManager.getSkin() === skinId) {
            Image($r('sys.media.ohos_ic_public_ok'))
              .width(16)
              .height(16)
              .fillColor(this.pal().accent);
          }
        }
        .width('100%')
        .padding({ left: 10, right: 12, top: 8, bottom: 8 })
        .borderRadius(14)
        .border({
          width: ThemeManager.getSkin() === skinId ? 1 : 0,
          color: this.pal().accent
        })
        .backgroundColor(ThemeManager.getSkin() === skinId ? this.pal().cardBg : Color.Transparent)
        .onClick(() => {
          this.selectSkin(skinId);
        });
      }, (skinId: string) => `skin_${skinId}`);
    }
    .width('100%')
    .padding({ left: 8, right: 8, bottom: 10 })
    .borderRadius(20)
    .backgroundColor(this.pal().cardBg)
    .border({ width: 0.5, color: this.pal().cardBorder })
    .shadow({ radius: 16, color: this.pal().cardShadow, offsetY: 6 })
    .margin({ top: 14 });
  }

  //皮肤色板：用该皮肤在当前深浅模式下的真实生效配色画迷你界面
  //（背景渐变 + 标题条/文本行 + 卡片 + 强调色圆点——"预览即真实"，同 Web 端 skin-swatch）
  @Builder
  SkinSwatch(skinId: string) {
    Stack({ alignContent: Alignment.TopStart }) {
      //背景渐变：皮肤 bgTop → bgMid → bgBottom
      Column()
        .width('100%')
        .height('100%')
        .linearGradient({
          angle: 135,
          colors: [
            [ThemeManager.previewPalette(skinId, this.isDark).bgTop, 0.0],
            [ThemeManager.previewPalette(skinId, this.isDark).bgMid, 0.5],
            [ThemeManager.previewPalette(skinId, this.isDark).bgBottom, 1.0]
          ]
        });
      //迷你标题条 + 文本行
      Column() {
        Column()
          .width(20)
          .height(4)
          .borderRadius(2)
          .backgroundColor(ThemeManager.previewPalette(skinId, this.isDark).textPrimary)
          .opacity(0.8);
        Column()
          .width(30)
          .height(3)
          .borderRadius(1.5)
          .backgroundColor(ThemeManager.previewPalette(skinId, this.isDark).textSecondary)
          .opacity(0.6)
          .margin({ top: 3 });
      }
      .margin({ left: 5, top: 5 });
      //迷你卡片 + 强调色圆点
      Column()
        .width(46)
        .height(14)
        .borderRadius(5)
        .backgroundColor(ThemeManager.previewPalette(skinId, this.isDark).cardBg)
        .border({
          width: 0.5,
          color: ThemeManager.previewPalette(skinId, this.isDark).cardBorder
        })
        .position({ x: 5, y: 21 });
      Column()
        .width(8)
        .height(8)
        .borderRadius(4)
        .backgroundColor(ThemeManager.previewPalette(skinId, this.isDark).accent)
        .position({ x: 9, y: 24 });
    }
    .width(56)
    .height(40)
    .borderRadius(10)
    .clip(true)
    .border({ width: 0.5, color: this.pal().cardBorder });
  }

  /** 选皮肤：校验/持久化/发布由 ThemeManager 收口，全站即时重着色（paletteEpoch 递增驱动） */
  selectSkin(skinId: string): void {
    if (ThemeManager.getSkin() === skinId) {
      return;
    }
    ThemeManager.setSkin(skinId);
  }

  //皮肤名称文案：id → 资源注册表（同 PlayTabConfig 模式），未知 id 回落原版文案
  skinLabel(skinId: string): Resource {
    const label: Resource | undefined = SKIN_LABELS[skinId];
    return label !== undefined ? label : $r('app.string.skin_none');
  }

  //皮肤描述文案：id → 资源注册表，未知 id 回落原版描述
  skinDesc(skinId: string): Resource {
    const desc: Resource | undefined = SKIN_DESCS[skinId];
    return desc !== undefined ? desc : $r('app.string.skin_none_desc');
  }
}
