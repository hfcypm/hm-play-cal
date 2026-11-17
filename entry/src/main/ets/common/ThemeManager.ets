import { util } from '@kit.ArkTS';
import { common } from '@kit.AbilityKit';
import { BusinessError } from '@kit.BasicServicesKit';
import { hilog } from '@kit.PerformanceAnalysisKit';
import { Prefs } from './Prefs';

const TAG: string = 'ThemeManager';

/** 主题模式：0 跟随系统 / 1 普通模式 / 2 夜间模式（持久化 'theme_mode'） */
export const THEME_MODE_SYSTEM: number = 0;
export const THEME_MODE_LIGHT: number = 1;
export const THEME_MODE_DARK: number = 2;

const THEME_MODE_KEY: string = 'theme_mode';

/** rawfile/theme_palette.json 单套调色板的原始结构（JSON.parse 一次性收窄用） */
interface ThemePaletteRaw {
  bgTop?: string;
  bgMid?: string;
  bgBottom?: string;
  cardBg?: string;
  cardBorder?: string;
  cardShadow?: string;
  textPrimary?: string;
  textSecondary?: string;
  textTertiary?: string;
  accent?: string;
  idle?: string;
  pillBg?: string;
  pillShadow?: string;
  barBg?: string;
  barBorder?: string;
  barShadow?: string;
  statusBarBg?: string;
  statusBarContent?: string;
}

/** theme_palette.json 顶层结构：light/dark 两套调色板 */
interface ThemePaletteConfigRaw {
  light?: ThemePaletteRaw;
  dark?: ThemePaletteRaw;
}

//单字段取色：配置缺失/类型不符回落默认值，缺一个补一个
function pickColor(value: string | undefined, fallback: string): string {
  return typeof value === 'string' && value.length > 0 ? value : fallback;
}

/**
 * 调色板：一套页面配色（背景渐变/卡片/文字/底栏/状态栏）
 * 生效值启动时由 rawfile/theme_palette.json 装载进内存（loadFromRawfile），
 * 内置 LIGHT/DARK 为兜底默认值：配置读取/解析失败或单字段缺失时逐级回落
 * 取色方式：组件内 pal() 方法按 isDark 二选一返回
 */
export class ThemePalette {
  readonly bgTop: string;
  readonly bgMid: string;
  readonly bgBottom: string;
  readonly cardBg: string;
  readonly cardBorder: string;
  readonly cardShadow: string;
  readonly textPrimary: string;
  readonly textSecondary: string;
  readonly textTertiary: string;
  readonly accent: string;
  readonly idle: string;
  readonly pillBg: string;
  readonly pillShadow: string;
  readonly barBg: string;
  readonly barBorder: string;
  readonly barShadow: string;
  readonly statusBarBg: string;
  readonly statusBarContent: string;

  constructor(bgTop: string, bgMid: string, bgBottom: string,
    cardBg: string, cardBorder: string, cardShadow: string,
    textPrimary: string, textSecondary: string, textTertiary: string,
    accent: string, idle: string,
    pillBg: string, pillShadow: string,
    barBg: string, barBorder: string, barShadow: string,
    statusBarBg: string, statusBarContent: string) {
    this.bgTop = bgTop;
    this.bgMid = bgMid;
    this.bgBottom = bgBottom;
    this.cardBg = cardBg;
    this.cardBorder = cardBorder;
    this.cardShadow = cardShadow;
    this.textPrimary = textPrimary;
    this.textSecondary = textSecondary;
    this.textTertiary = textTertiary;
    this.accent = accent;
    this.idle = idle;
    this.pillBg = pillBg;
    this.pillShadow = pillShadow;
    this.barBg = barBg;
    this.barBorder = barBorder;
    this.barShadow = barShadow;
    this.statusBarBg = statusBarBg;
    this.statusBarContent = statusBarContent;
  }

  /** 内置浅色默认值（theme_palette.json light 段的兜底） */
  private static readonly LIGHT: ThemePalette = new ThemePalette(
    '#E3EAF5', '#F4F6FA', '#EAEEF5',
    'rgba(255,255,255,0.60)', 'rgba(255,255,255,0.60)', 'rgba(50,65,90,0.08)',
    '#333333', '#666666', '#999999',
    '#E8423F', '#8A8F99',
    'rgba(255,255,255,0.92)', 'rgba(50,65,90,0.12)',
    'rgba(255,255,255,0.78)', 'rgba(255,255,255,0.70)', 'rgba(50,65,90,0.15)',
    '#E3EAF5', '#000000');

  /** 内置深色默认值（theme_palette.json dark 段的兜底） */
  private static readonly DARK: ThemePalette = new ThemePalette(
    '#0F1420', '#151B2C', '#101626',
    'rgba(255,255,255,0.07)', 'rgba(255,255,255,0.08)', 'rgba(0,0,0,0.30)',
    '#ECEFF7', '#A6AFC2', '#6C7590',
    '#FF7866', '#8A93A6',
    'rgba(46,54,74,0.95)', 'rgba(0,0,0,0.35)',
    'rgba(20,26,42,0.80)', 'rgba(255,255,255,0.10)', 'rgba(0,0,0,0.40)',
    '#0F1420', '#FFFFFF');

  //内存中的生效调色板：初始为内置默认，启动装载配置后覆盖（声明须在 LIGHT/DARK 之后）
  private static loadedLight: ThemePalette = ThemePalette.LIGHT;
  private static loadedDark: ThemePalette = ThemePalette.DARK;

  static light(): ThemePalette {
    return ThemePalette.loadedLight;
  }

  static dark(): ThemePalette {
    return ThemePalette.loadedDark;
  }

  /**
   * 启动装载：读取 rawfile/theme_palette.json 进内存（UI 渲染前调一次）
   * light/dark 两段独立装载互不影响；读取/解析失败保留内置默认值
   */
  static loadFromRawfile(context: common.Context): void {
    try {
      const raw: Uint8Array = context.resourceManager.getRawFileContentSync('theme_palette.json');
      const text: string = new util.TextDecoder('utf-8').decodeToString(raw);
      const config: ThemePaletteConfigRaw = JSON.parse(text) as ThemePaletteConfigRaw;
      if (config.light) {
        ThemePalette.loadedLight = ThemePalette.fromRaw(config.light, ThemePalette.LIGHT);
      }
      if (config.dark) {
        ThemePalette.loadedDark = ThemePalette.fromRaw(config.dark, ThemePalette.DARK);
      }
    } catch (error) {
      const err: BusinessError = error as BusinessError;
      hilog.error(0x0000, TAG, `load theme_palette.json failed, code: ${err.code}, msg: ${err.message}`);
    }
  }

  /** 配置段 → 调色板：逐字段覆盖默认值（缺失/类型不符回落一个补一个） */
  private static fromRaw(raw: ThemePaletteRaw, fallback: ThemePalette): ThemePalette {
    return new ThemePalette(
      pickColor(raw.bgTop, fallback.bgTop),
      pickColor(raw.bgMid, fallback.bgMid),
      pickColor(raw.bgBottom, fallback.bgBottom),
      pickColor(raw.cardBg, fallback.cardBg),
      pickColor(raw.cardBorder, fallback.cardBorder),
      pickColor(raw.cardShadow, fallback.cardShadow),
      pickColor(raw.textPrimary, fallback.textPrimary),
      pickColor(raw.textSecondary, fallback.textSecondary),
      pickColor(raw.textTertiary, fallback.textTertiary),
      pickColor(raw.accent, fallback.accent),
      pickColor(raw.idle, fallback.idle),
      pickColor(raw.pillBg, fallback.pillBg),
      pickColor(raw.pillShadow, fallback.pillShadow),
      pickColor(raw.barBg, fallback.barBg),
      pickColor(raw.barBorder, fallback.barBorder),
      pickColor(raw.barShadow, fallback.barShadow),
      pickColor(raw.statusBarBg, fallback.statusBarBg),
      pickColor(raw.statusBarContent, fallback.statusBarContent));
  }
}

/**
 * 主题管理器：
 * - 三态模式持久化在 Preferences（'theme_mode'），应用启动时读回
 * - 调色板启动时由 rawfile/theme_palette.json 装载进内存（ThemePalette.loadFromRawfile）
 * - isDark 通过 AppStorage('themeIsDark') 发布，各组件 @StorageProp 订阅刷新
 * - 跟随系统模式由 PlayHM 的 mediaquery 深色监听喂 onSystemDarkChange
 * 主题不使用 setColorMode/资源 dark 目录：现有页面统一走代码侧调色板
 */
export class ThemeManager {
  private static mode: number = THEME_MODE_SYSTEM;
  private static systemDark: boolean = false;
  private static isDark: boolean = false;

  /** 启动初始化：装载调色板配置 + 读回持久化模式，计算并发布 isDark（Prefs.init 之后再调） */
  static async init(context: common.Context): Promise<void> {
    //同步装载：调色板进内存后才进 UI 渲染，失败回落内置默认值
    ThemePalette.loadFromRawfile(context);
    const stored: string = await Prefs.getString(THEME_MODE_KEY, `${THEME_MODE_SYSTEM}`);
    const parsed: number = Number(stored);
    if (parsed === THEME_MODE_LIGHT || parsed === THEME_MODE_DARK || parsed === THEME_MODE_SYSTEM) {
      ThemeManager.mode = parsed;
    }
    ThemeManager.publish();
  }

  static getMode(): number {
    return ThemeManager.mode;
  }

  /** 切换模式：持久化 + 重算发布 */
  static async setMode(mode: number): Promise<void> {
    ThemeManager.mode = mode;
    await Prefs.putString(THEME_MODE_KEY, `${mode}`);
    ThemeManager.publish();
  }

  /** 系统深色变化（mediaquery 监听喂入）：仅跟随系统模式生效 */
  static onSystemDarkChange(systemDark: boolean): void {
    ThemeManager.systemDark = systemDark;
    if (ThemeManager.mode === THEME_MODE_SYSTEM) {
      ThemeManager.publish();
    }
  }

  private static publish(): void {
    const dark: boolean = ThemeManager.mode === THEME_MODE_DARK ? true
      : ThemeManager.mode === THEME_MODE_LIGHT ? false : ThemeManager.systemDark;
    if (dark !== ThemeManager.isDark) {
      ThemeManager.isDark = dark;
      AppStorage.setOrCreate('themeIsDark', dark);
    }
  }
}
