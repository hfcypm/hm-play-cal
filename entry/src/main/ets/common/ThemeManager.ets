import { Prefs } from './Prefs';

/** 主题模式：0 跟随系统 / 1 普通模式 / 2 夜间模式（持久化 'theme_mode'） */
export const THEME_MODE_SYSTEM: number = 0;
export const THEME_MODE_LIGHT: number = 1;
export const THEME_MODE_DARK: number = 2;

const THEME_MODE_KEY: string = 'theme_mode';

/**
 * 调色板：一套页面配色（背景渐变/卡片/文字/底栏/状态栏）
 * light 对齐现有浅色视觉；dark 为夜间方案（深蓝黑渐变 + 低亮度白卡 + 分级灰字）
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

  static light(): ThemePalette {
    return ThemePalette.LIGHT;
  }

  static dark(): ThemePalette {
    return ThemePalette.DARK;
  }

  private static readonly LIGHT: ThemePalette = new ThemePalette(
    '#E3EAF5', '#F4F6FA', '#EAEEF5',
    'rgba(255,255,255,0.60)', 'rgba(255,255,255,0.60)', 'rgba(50,65,90,0.08)',
    '#333333', '#666666', '#999999',
    '#E8423F', '#8A8F99',
    'rgba(255,255,255,0.92)', 'rgba(50,65,90,0.12)',
    'rgba(255,255,255,0.78)', 'rgba(255,255,255,0.70)', 'rgba(50,65,90,0.15)',
    '#FFFFFF', '#000000');

  private static readonly DARK: ThemePalette = new ThemePalette(
    '#0F1420', '#151B2C', '#101626',
    'rgba(255,255,255,0.07)', 'rgba(255,255,255,0.08)', 'rgba(0,0,0,0.30)',
    '#ECEFF7', '#A6AFC2', '#6C7590',
    '#FF7866', '#8A93A6',
    'rgba(46,54,74,0.95)', 'rgba(0,0,0,0.35)',
    'rgba(20,26,42,0.80)', 'rgba(255,255,255,0.10)', 'rgba(0,0,0,0.40)',
    '#0F1420', '#FFFFFF');
}

/**
 * 主题管理器：
 * - 三态模式持久化在 Preferences（'theme_mode'），应用启动时读回
 * - isDark 通过 AppStorage('themeIsDark') 发布，各组件 @StorageProp 订阅刷新
 * - 跟随系统模式由 PlayHM 的 mediaquery 深色监听喂 onSystemDarkChange
 * 主题不使用 setColorMode/资源 dark 目录：现有页面全部硬编码色，统一走代码侧调色板
 */
export class ThemeManager {
  private static mode: number = THEME_MODE_SYSTEM;
  private static systemDark: boolean = false;
  private static isDark: boolean = false;

  /** 启动初始化：读回持久化模式，计算并发布 isDark（Prefs.init 之后再调） */
  static async init(): Promise<void> {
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
