import { Prefs } from '../common/Prefs';
import {
  ThemeManager,
  ThemePalette,
  THEME_MODE_SYSTEM,
  THEME_MODE_LIGHT,
  THEME_MODE_DARK
} from '../common/ThemeManager';
import { UserManager, STORAGE_LOGGED, STORAGE_USER } from '../common/UserManager';
import { Routes } from '../common/Routes';
import { Dimens } from '../common/Dimens';
import { User } from '../data/user/User';
import { i18n } from '@kit.LocalizationKit';
import { BusinessError } from '@kit.BasicServicesKit';
import { hilog } from '@kit.PerformanceAnalysisKit';

const TAG: string = 'Mine';

/** 用户自记的语言选择键：系统 setAppPreferredLanguage 只存最终语言，"跟随系统"意图需自己记 */
const LANG_KEY: string = 'app_language';

/** 语言选项：tag 传 i18n.System.setAppPreferredLanguage，'default' = 跟随系统（冷启动生效） */
class LanguageOption {
  readonly tag: string;
  readonly label: Resource;

  constructor(tag: string, label: Resource) {
    this.tag = tag;
    this.label = label;
  }
}

/** 主题选项：mode 对应 THEME_MODE_* 常量 */
class ThemeOption {
  readonly mode: number;
  readonly label: Resource;

  constructor(mode: number, label: Resource) {
    this.mode = mode;
    this.label = label;
  }
}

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
 * 我 tab（PlayHM 第 5 页签）：
 * - 玻璃用户卡：已登录 = 头像首字母圆 + 昵称 + 积分/等级/排名三统计 + 退出登录；
 *   未登录 = 占位头像 + 去登录 CTA
 * - 设置卡：语言行（bindPopup 三选：跟随系统/简体中文/English，setAppPreferredLanguage 冷启动生效）
 *   与主题行（bindPopup 三选：跟随系统/普通/夜间，ThemeManager 切调色板即时生效）
 * - 节日皮肤卡：7 套皮肤（原版 + 春节/圣诞/万圣节/中秋/七夕/端午）竖排选择器，
 *   色板用真实配色画迷你界面（预览即真实），点一下全站即时切换、重启保持
 *   （ThemeManager.setSkin，与主题三态正交叠加；同步自 next-play-hm「节日皮肤」功能）
 * - 登录态经 AppStorage 订阅（'wanLogged'/'wanUser'）：登录/注册/退出（可能在登录/注册页发生）
 *   由 UserManager 发布，本页 @StorageProp 即时刷新，无需页面间传引用
 * - @StorageProp('themeIsDark') 订阅主题：深浅色即时切换
 */
@Component
export struct Mine {
  navPathStack: NavPathStack = new NavPathStack();
  //登录态订阅：UserManager publish 到 AppStorage，本页即时刷新
  @StorageProp(STORAGE_LOGGED) logged: boolean = false;
  @StorageProp(STORAGE_USER) user: User | null = null;
  @StorageProp('themeIsDark') isDark: boolean = false;
  //主题/皮肤发布计数：ThemeManager 每次切换递增；pal() 读取作渲染依赖锚点，
  //保证切皮肤（深浅不变）时本组件也即时重着色
  @StorageProp('paletteEpoch') paletteEpoch: number = 0;
  //语言/主题菜单弹层开关
  @State langMenuVisible: boolean = false;
  @State themeMenuVisible: boolean = false;
  //当前语言选择（'default' | 'zh-CN' | 'en-US'）：aboutToAppear 从 Prefs 读回
  @State currentLang: string = 'default';
  //当前主题模式（THEME_MODE_*）：aboutToAppear 从 ThemeManager 读回
  @State themeMode: number = THEME_MODE_SYSTEM;
  //选项表：语言三选 + 主题三选
  langOptions: LanguageOption[] = [
    new LanguageOption('default', $r('app.string.language_system')),
    new LanguageOption('zh-CN', $r('app.string.language_zh')),
    new LanguageOption('en-US', $r('app.string.language_en'))
  ];
  themeOptions: ThemeOption[] = [
    new ThemeOption(THEME_MODE_SYSTEM, $r('app.string.theme_mode_system')),
    new ThemeOption(THEME_MODE_LIGHT, $r('app.string.theme_mode_light')),
    new ThemeOption(THEME_MODE_DARK, $r('app.string.theme_mode_dark'))
  ];

  aboutToAppear(): void {
    Prefs.getString(LANG_KEY, 'default').then((value: string) => {
      this.currentLang = value;
    });
    this.themeMode = ThemeManager.getMode();
  }

  build() {
    //页面架构：Stack 底层滚动内容 + 底部对齐固定层（退出登录，悬于导航 tabs 之上不重叠）
    Stack({ alignContent: Alignment.Bottom }) {
      Scroll() {
        Column() {
        //页面大标题（左右 15 由容器统一 padding 提供）
        Text($r('app.string.mine_title'))
          .fontSize(26)
          .fontWeight(FontWeight.Bold)
          .fontColor(this.pal().textPrimary)
          .width('100%')
          .padding({ top: 12 });

        //用户卡：登录 = 信息 + 三统计；未登录 = 引导 CTA
        Column({ space: 16 }) {
          Row({ space: 14 }) {
            if (this.logged && this.user !== null) {
              Text(this.avatarLetter())
                .fontSize(24)
                .fontWeight(FontWeight.Medium)
                .fontColor(Color.White)
                .width(56)
                .height(56)
                .borderRadius(28)
                .textAlign(TextAlign.Center)
                .backgroundColor(this.pal().accent);
              Column({ space: 3 }) {
                Text(this.user.displayName())
                  .fontSize(18)
                  .fontWeight(FontWeight.Medium)
                  .fontColor(this.pal().textPrimary)
                  .maxLines(1)
                  .textOverflow({ overflow: TextOverflow.Ellipsis });
                Text(this.user.username)
                  .fontSize(12)
                  .fontColor(this.pal().textTertiary)
                  .maxLines(1)
                  .textOverflow({ overflow: TextOverflow.Ellipsis });
              }
              .layoutWeight(1)
              .alignItems(HorizontalAlign.Start);
            } else {
              Stack() {
                Image($r('app.media.tab_mine'))
                  .width(28)
                  .height(28)
                  .fillColor(this.pal().idle);
              }
              .width(56)
              .height(56)
              .borderRadius(28)
              .backgroundColor(this.pal().cardBg)
              .border({ width: 0.5, color: this.pal().cardBorder });

              Column({ space: 3 }) {
                Text($r('app.string.mine_not_logged_in'))
                  .fontSize(18)
                  .fontWeight(FontWeight.Medium)
                  .fontColor(this.pal().textPrimary);
                Text($r('app.string.mine_login_hint'))
                  .fontSize(12)
                  .fontColor(this.pal().textTertiary);
              }
              .layoutWeight(1)
              .alignItems(HorizontalAlign.Start);
            }
          }
          .width('100%');

          if (this.logged && this.user !== null) {
            //三统计：积分/等级/排名
            Row() {
              this.StatCell(`${this.user.coinCount}`, $r('app.string.mine_stat_coin'));
              this.StatCell(`${this.user.level}`, $r('app.string.mine_stat_level'));
              this.StatCell(`${this.user.rank}`, $r('app.string.mine_stat_rank'));
            }
            .width('100%');
          } else {
            //去登录 CTA：整卡可点（大热区），按钮态视觉
            Button($r('app.string.mine_go_login'))
              .width('100%')
              .height(42)
              .fontSize(15)
              .fontWeight(FontWeight.Medium)
              .fontColor(Color.White)
              .backgroundColor(this.pal().accent)
              .borderRadius(21)
              .onClick(() => {
                this.navPathStack.pushPath({ name: Routes.WAN_LOGIN });
              });
          }
        }
        .alignItems(HorizontalAlign.Start)
        .width('100%')
        .padding(18)
        .borderRadius(20)
        .backgroundColor(this.pal().cardBg)
        .border({ width: 0.5, color: this.pal().cardBorder })
        .shadow({ radius: 16, color: this.pal().cardShadow, offsetY: 6 })
        .margin({ top: 16 });

        //设置卡：语言行 + 主题行（bindPopup 磨砂菜单选择）
        Column() {
          //语言行
          Row() {
            Text($r('app.string.mine_setting_language'))
              .fontSize(15)
              .fontColor(this.pal().textPrimary);
            Blank();
            Text(this.langLabel())
              .fontSize(13)
              .fontColor(this.pal().textTertiary);
            Text('›')
              .fontSize(16)
              .fontColor(this.pal().textTertiary)
              .margin({ left: 6 });
          }
          .width('100%')
          .height(52)
          .padding({ left: 16, right: 16 })
          .bindPopup(this.langMenuVisible, {
            builder: this.LangMenuBuilder(),
            placement: Placement.BottomLeft,
            popupColor: Color.Transparent,
            enableArrow: false,
            autoCancel: true
          })
          .onClick(() => {
            this.langMenuVisible = !this.langMenuVisible;
            this.themeMenuVisible = false;
          });

          Divider()
            .color(this.pal().cardBorder)
            .margin({ left: 16, right: 16 });

          //主题行
          Row() {
            Text($r('app.string.mine_setting_theme'))
              .fontSize(15)
              .fontColor(this.pal().textPrimary);
            Blank();
            Text(this.themeLabel())
              .fontSize(13)
              .fontColor(this.pal().textTertiary);
            Text('›')
              .fontSize(16)
              .fontColor(this.pal().textTertiary)
              .margin({ left: 6 });
          }
          .width('100%')
          .height(52)
          .padding({ left: 16, right: 16 })
          .bindPopup(this.themeMenuVisible, {
            builder: this.ThemeMenuBuilder(),
            placement: Placement.BottomLeft,
            popupColor: Color.Transparent,
            enableArrow: false,
            autoCancel: true
          })
          .onClick(() => {
            this.themeMenuVisible = !this.themeMenuVisible;
            this.langMenuVisible = false;
          });
        }
        .width('100%')
        .borderRadius(20)
        .clip(true)
        .backgroundColor(this.pal().cardBg)
        .border({ width: 0.5, color: this.pal().cardBorder })
        .shadow({ radius: 16, color: this.pal().cardShadow, offsetY: 6 })
        .margin({ top: 14 });

        //节日皮肤卡：7 套皮肤竖排选择器，点一下全站即时切换（与 Web 端 SkinPicker 卡片同构）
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

        //底部收尾留白：给悬浮底栏（72）+ 固定底部的退出按钮（~66 + 间距）让位，
        //内容滚动到头时最后一张卡也能完整露出
        Row().height(160).width('100%');
      }
      .width('100%')
      //内容区域左右统一 15：容器 padding 收边。
      //不能在卡片上加 margin：卡片 width('100%') 按父容器内容宽计算，
      //margin 叠在外面会各溢出 15，Column 居中后视觉抵消 → 卡片贴屏幕
      .padding({ left: 15, right: 15 });
      }
      .scrollBar(BarState.Off)
      .width('100%')
      .height('100%')
      .edgeEffect(EdgeEffect.Spring)
      .align(Alignment.Top);

      //退出登录（仅登录态可见）：Stack 底部对齐固定在页面最底部，
      //距底 = 悬浮底栏总高（栏高+离底距离）+ 视觉间距，悬于导航 tabs 之上不重叠；
      //外层 Column 收左右 15（width 100% 再加 margin 会溢出居中抵消 → 贴屏）
      if (this.logged) {
        Column() {
          Text($r('app.string.mine_logout'))
            .fontSize(15)
            .fontColor(this.pal().accent)
            .width('100%')
            .height(52)
            .textAlign(TextAlign.Center)
            .borderRadius(20)
            .backgroundColor(this.pal().cardBg)
            .border({ width: 0.5, color: this.pal().cardBorder })
            .shadow({ radius: 16, color: this.pal().cardShadow, offsetY: 6 })
            .onClick(() => {
              this.confirmLogout();
            });
        }
        .width('100%')
        .padding({
          left: 15,
          right: 15,
          bottom: Dimens.BOTTOM_BAR_TOTAL_HEIGHT + Dimens.BOTTOM_BAR_TOP_GAP
        });
      }
    }
    .width('100%')
    .height('100%')
    .backgroundColor(this.pal().bgTop)
    .linearGradient({
      angle: 180,
      colors: [[this.pal().bgTop, 0.0], [this.pal().bgMid, 0.4], [this.pal().bgBottom, 1.0]]
    });
  }

  //统计单元格：值 + 标签，等分一行
  @Builder
  StatCell(value: string, label: Resource) {
    Column({ space: 2 }) {
      Text(value)
        .fontSize(18)
        .fontWeight(FontWeight.Medium)
        .fontColor(this.pal().textPrimary);
      Text(label)
        .fontSize(11)
        .fontColor(this.pal().textTertiary);
    }
    .layoutWeight(1);
  }

  //语言选择菜单：磨砂卡片，当前选择打勾
  @Builder
  LangMenuBuilder() {
    Column() {
      ForEach(this.langOptions, (option: LanguageOption) => {
        Row() {
          Text(option.label)
            .fontSize(14)
            .fontColor(this.pal().textPrimary);
          Blank();
          if (this.currentLang === option.tag) {
            Image($r('sys.media.ohos_ic_public_ok'))
              .width(16)
              .height(16)
              .fillColor(this.pal().accent);
          }
        }
        .width('100%')
        .height(42)
        .padding({ left: 14, right: 14 })
        .borderRadius(10)
        .onClick(() => {
          this.selectLanguage(option.tag);
        });
      }, (option: LanguageOption) => `lang_${option.tag}`);
    }
    .width(170)
    .padding(6)
    .borderRadius(16)
    .backgroundColor(this.menuBg())
    .backgroundBlurStyle(BlurStyle.COMPONENT_THIN)
    .border({ width: 0.5, color: this.pal().cardBorder })
    .shadow({ radius: 24, color: this.pal().cardShadow, offsetY: 6 });
  }

  //主题选择菜单：磨砂卡片，当前模式打勾
  @Builder
  ThemeMenuBuilder() {
    Column() {
      ForEach(this.themeOptions, (option: ThemeOption) => {
        Row() {
          Text(option.label)
            .fontSize(14)
            .fontColor(this.pal().textPrimary);
          Blank();
          if (this.themeMode === option.mode) {
            Image($r('sys.media.ohos_ic_public_ok'))
              .width(16)
              .height(16)
              .fillColor(this.pal().accent);
          }
        }
        .width('100%')
        .height(42)
        .padding({ left: 14, right: 14 })
        .borderRadius(10)
        .onClick(() => {
          this.selectTheme(option.mode);
        });
      }, (option: ThemeOption) => `theme_${option.mode}`);
    }
    .width(170)
    .padding(6)
    .borderRadius(16)
    .backgroundColor(this.menuBg())
    .backgroundBlurStyle(BlurStyle.COMPONENT_THIN)
    .border({ width: 0.5, color: this.pal().cardBorder })
    .shadow({ radius: 24, color: this.pal().cardShadow, offsetY: 6 });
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

  /** 选语言：setAppPreferredLanguage 冷启动生效，选择意图自己持久化，toast 提示需重启 */
  async selectLanguage(tag: string): Promise<void> {
    this.langMenuVisible = false;
    if (this.currentLang === tag) {
      return;
    }
    try {
      //先落盘再切换：ensure 写入完成，避免提示重启后进程被杀导致意图丢失
      await Prefs.putString(LANG_KEY, tag);
      i18n.System.setAppPreferredLanguage(tag);
      this.currentLang = tag;
      this.toast($r('app.string.language_restart_hint'));
    } catch (error) {
      const err: BusinessError = error as BusinessError;
      hilog.error(0x0000, TAG, `setAppPreferredLanguage failed, code: ${err.code}, msg: ${err.message}`);
    }
  }

  /** 选主题：ThemeManager 持久化模式并发布 isDark，全页面调色板即时切换 */
  selectTheme(mode: number): void {
    this.themeMenuVisible = false;
    if (this.themeMode === mode) {
      return;
    }
    this.themeMode = mode;
    ThemeManager.setMode(mode);
  }

  /** 退出登录二次确认 */
  confirmLogout(): void {
    AlertDialog.show({
      message: $r('app.string.logout_confirm'),
      primaryButton: {
        value: $r('app.string.common_cancel'),
        action: () => {
        }
      },
      secondaryButton: {
        value: $r('app.string.common_confirm'),
        fontColor: this.pal().accent,
        action: () => {
          UserManager.getInstance().logout();
        }
      },
      alignment: DialogAlignment.Center
    });
  }

  //头像字母：展示名首字符（拉丁统一大写）
  avatarLetter(): string {
    const user: User | null = this.user;
    if (user === null) {
      return '?';
    }
    const name: string = user.displayName();
    if (name === '') {
      return '?';
    }
    return name.substring(0, 1).toUpperCase();
  }

  //当前语言选项的展示文案
  langLabel(): Resource {
    for (const option of this.langOptions) {
      if (option.tag === this.currentLang) {
        return option.label;
      }
    }
    return $r('app.string.language_system');
  }

  //当前主题模式的展示文案
  themeLabel(): Resource {
    for (const option of this.themeOptions) {
      if (option.mode === this.themeMode) {
        return option.label;
      }
    }
    return $r('app.string.theme_mode_system');
  }

  //弹出菜单底色：随主题取近实底
  menuBg(): string {
    return this.isDark ? 'rgba(30,37,56,0.96)' : 'rgba(255,255,255,0.96)';
  }

  pal(): ThemePalette {
    //读取发布计数建立渲染依赖：主题/皮肤切换发布后（epoch+1）本组件重新取色
    const revision: number = this.paletteEpoch;
    return revision >= 0 && this.isDark ? ThemePalette.dark() : ThemePalette.light();
  }

  toast(message: ResourceStr): void {
    this.getUIContext().getPromptAction().showToast({ message: message });
  }
}
