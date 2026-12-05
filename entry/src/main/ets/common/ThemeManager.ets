import { util } from '@kit.ArkTS';
import { common } from '@kit.AbilityKit';
import { BusinessError } from '@kit.BasicServicesKit';
import { hilog } from '@kit.PerformanceAnalysisKit';
import { Prefs } from './Prefs';
import {
  PaletteOverrideRaw,
  SkinOverridePair,
  SKIN_IDS,
  SKIN_NONE,
  resolveSkinId,
  parseSkinConfig,
  skinOverrideFor
} from './SkinConfig';

import { KEY_PALETTE_EPOCH, KEY_THEME_IS_DARK } from './AppStorageKeys';
const TAG: string = 'ThemeManager';

/** 主题模式：0 跟随系统 / 1 普通模式 / 2 夜间模式（持久化 'theme_mode'） */
export const THEME_MODE_SYSTEM: number = 0;
export const THEME_MODE_LIGHT: number = 1;
export const THEME_MODE_DARK: number = 2;

const THEME_MODE_KEY: string = 'theme_mode';
/** 节日皮肤持久化键（与 Web 端 cookie 'app_skin' 同名，语义对齐；值为 SKIN_IDS 之一） */
const SKIN_KEY: string = 'app_skin';
/** 皮肤配置 rawfile 文件名（缺失/损坏时所有皮肤退化为原版） */
const SKIN_RAWFILE: string = 'skin_palettes.json';

/** rawfile/theme_palette.json 顶层结构：light/dark 两套调色板（JSON.parse 一次性收窄用） */
interface ThemePaletteConfigRaw {
  light?: PaletteOverrideRaw;
  dark?: PaletteOverrideRaw;
}

//单字段取色：配置缺失/类型不符回落默认值，缺一个补一个
function pickColor(value: string | undefined, fallback: string): string {
  return typeof value === 'string' && value.length > 0 ? value : fallback;
}

/**
 * 调色板：一套页面配色（背景渐变/卡片/文字/底栏/状态栏）
 * 双层结构（节日皮肤支持）：
 * - baseLight/baseDark：基础调色板（内置默认 → rawfile/theme_palette.json 装载覆盖）
 * - loadedLight/loadedDark：生效调色板 = 基础 + 当前皮肤逐字段覆盖（组件 light()/dark() 读这层）
 * 组件内 pal() 方法按 isDark 二选一返回；发布计数 'paletteEpoch' 驱动切换后重着色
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

  //内存中的生效调色板：初始为内置默认，启动装载配置/应用皮肤后重算（声明须在 LIGHT/DARK 之后）
  private static loadedLight: ThemePalette = ThemePalette.LIGHT;
  private static loadedDark: ThemePalette = ThemePalette.DARK;
  //基础调色板（皮肤叠加前）：换皮肤时由基础重算生效层，原版/未覆盖字段始终从这里回落
  private static baseLight: ThemePalette = ThemePalette.LIGHT;
  private static baseDark: ThemePalette = ThemePalette.DARK;

  static light(): ThemePalette {
    return ThemePalette.loadedLight;
  }

  static dark(): ThemePalette {
    return ThemePalette.loadedDark;
  }

  /** 基础调色板访问器：previewPalette 计算"非当前选中皮肤"的预览色板用 */
  static basePalette(dark: boolean): ThemePalette {
    return dark ? ThemePalette.baseDark : ThemePalette.baseLight;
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
        ThemePalette.baseLight = ThemePalette.loadedLight;
      }
      if (config.dark) {
        ThemePalette.loadedDark = ThemePalette.fromRaw(config.dark, ThemePalette.DARK);
        ThemePalette.baseDark = ThemePalette.loadedDark;
      }
    } catch (error) {
      const err: BusinessError = error as BusinessError;
      hilog.error(0x0000, TAG, `load theme_palette.json failed, code: ${err.code}, msg: ${err.message}`);
    }
  }

  /** 配置段 → 调色板：逐字段覆盖默认值（缺失/类型不符回落一个补一个） */
  private static fromRaw(raw: PaletteOverrideRaw, fallback: ThemePalette): ThemePalette {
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

  /**
   * 应用皮肤覆盖：按 light/dark 两段在基础调色板上逐字段重算生效调色板。
   * 段为 undefined（原版/未配置/缺段）= 该模式沿用基础调色板
   */
  static applySkinOverrides(lightRaw: PaletteOverrideRaw | undefined,
    darkRaw: PaletteOverrideRaw | undefined): void {
    ThemePalette.loadedLight = ThemePalette.withSkin(ThemePalette.baseLight, lightRaw, false);
    ThemePalette.loadedDark = ThemePalette.withSkin(ThemePalette.baseDark, darkRaw, true);
  }

  /**
   * 纯函数：基础调色板 + 皮肤覆盖段 → 新生效调色板（不改状态，单测/预览共用）。
   * 状态栏跟随约定：覆盖段未显式给 statusBarBg/statusBarContent 时，
   * 跟随该段 bgTop 与深浅前景色（与内置默认调色板的行为一致）
   */
  static withSkin(base: ThemePalette, raw: PaletteOverrideRaw | undefined, dark: boolean): ThemePalette {
    if (raw === undefined) {
      return base;
    }
    const bgTop: string = pickColor(raw.bgTop, base.bgTop);
    const statusBarBg: string = pickColor(raw.statusBarBg, bgTop);
    const statusBarContent: string = pickColor(raw.statusBarContent, dark ? '#FFFFFF' : '#000000');
    return new ThemePalette(
      bgTop,
      pickColor(raw.bgMid, base.bgMid),
      pickColor(raw.bgBottom, base.bgBottom),
      pickColor(raw.cardBg, base.cardBg),
      pickColor(raw.cardBorder, base.cardBorder),
      pickColor(raw.cardShadow, base.cardShadow),
      pickColor(raw.textPrimary, base.textPrimary),
      pickColor(raw.textSecondary, base.textSecondary),
      pickColor(raw.textTertiary, base.textTertiary),
      pickColor(raw.accent, base.accent),
      pickColor(raw.idle, base.idle),
      pickColor(raw.pillBg, base.pillBg),
      pickColor(raw.pillShadow, base.pillShadow),
      pickColor(raw.barBg, base.barBg),
      pickColor(raw.barBorder, base.barBorder),
      pickColor(raw.barShadow, base.barShadow),
      statusBarBg,
      statusBarContent);
  }
}

/**
 * 主题与节日皮肤管理器：
 * - 三态模式与皮肤选择分别持久化在 Preferences（'theme_mode' / 'app_skin'），应用启动时读回
 * - 调色板启动时由 rawfile/theme_palette.json 装载进内存（ThemePalette.loadFromRawfile）；
 *   节日皮肤配置由 rawfile/skin_palettes.json 装载（SkinConfig.parseSkinConfig），
 *   皮肤与三态正交叠加：生效调色板 = 基础 + 当前皮肤覆盖段
 * - isDark 经 AppStorage('themeIsDark') 发布；发布计数 epoch 经 AppStorage('paletteEpoch') 发布——
 *   切皮肤不改变深浅时 themeIsDark 不变，组件凭 epoch 读取锚点保证整站即时重着色
 * - 跟随系统模式由 PlayHM 的 mediaquery 深色监听喂 onSystemDarkChange
 * 主题不使用 setColorMode/资源 dark 目录：现有页面统一走代码侧调色板
 */
export class ThemeManager {
  private static mode: number = THEME_MODE_SYSTEM;
  private static systemDark: boolean = false;
  private static isDark: boolean = false;
  //当前节日皮肤 id（SKIN_IDS 之一，'none' = 原版）
  private static skin: string = SKIN_NONE;
  //皮肤配置表：id → light/dark 覆盖段（启动装载，缺失时为空表 = 所有皮肤退化原版）
  private static skinMap: Map<string, SkinOverridePair> = new Map<string, SkinOverridePair>();
  //发布计数：每次主题/皮肤变更递增，组件订阅 'paletteEpoch' 作为渲染依赖锚点
  private static epoch: number = 0;

  /** 同步装载 internals：调色板 + 皮肤配置（initSync / init 共用，全部带失败回落，禁止外抛） */
  private static loadConfigs(context: common.Context): void {
    //调色板进内存后才进 UI 渲染，失败回落内置默认值
    ThemePalette.loadFromRawfile(context);
    //节日皮肤配置装载：文件缺失/损坏 → 空表（所有皮肤退化原版，不崩溃）
    ThemeManager.skinMap = parseSkinConfig(ThemeManager.readRawFileText(context, SKIN_RAWFILE));
  }

  /**
   * 同步预装载（EntryAbility.onCreate 最前调用，防首帧闪屏）：
   * onCreate 先于 onWindowStageCreate 完成；先把 rawfile 调色板装进内存并按"原版"应用发布一次——
   * 首帧 UI 直接拿到 rawfile 覆盖过的基础调色板，而非内置浅色兜底。
   * 此时皮肤 id 尚未从 Preferences 读出，天然按原版渲染；异步 init 读回模式/皮肤后重算发布（幂等）
   */
  static initSync(context: common.Context): void {
    ThemeManager.loadConfigs(context);
    ThemeManager.applySkin();
    ThemeManager.publish();
  }

  /** 启动初始化：装载调色板/皮肤配置 + 读回持久化模式与皮肤，计算并发布 isDark 与 epoch（Prefs.init 之后再调；可在 initSync 之后重复调用） */
  static async init(context: common.Context): Promise<void> {
    ThemeManager.loadConfigs(context);
    const stored: string = await Prefs.getString(THEME_MODE_KEY, `${THEME_MODE_SYSTEM}`);
    const parsed: number = Number(stored);
    if (parsed === THEME_MODE_LIGHT || parsed === THEME_MODE_DARK || parsed === THEME_MODE_SYSTEM) {
      ThemeManager.mode = parsed;
    }
    //皮肤读回：非法值（篡改/旧数据）回落原版，再应用覆盖并发布
    const storedSkin: string = await Prefs.getString(SKIN_KEY, SKIN_NONE);
    ThemeManager.skin = resolveSkinId(storedSkin);
    ThemeManager.applySkin();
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

  /** 当前节日皮肤 id（'none' = 原版） */
  static getSkin(): string {
    return ThemeManager.skin;
  }

  /** 全部可选皮肤 id（选择器展示顺序，'none' 固定第一；返回副本防外部改动注册表） */
  static getSkinIds(): string[] {
    return SKIN_IDS.slice();
  }

  /** 选皮肤：校验 + 持久化 + 重算生效调色板 + 发布（全站即时切换，与 Web 端 setSkin 语义一致） */
  static async setSkin(skinId: string): Promise<void> {
    ThemeManager.skin = resolveSkinId(skinId);
    await Prefs.putString(SKIN_KEY, ThemeManager.skin);
    ThemeManager.applySkin();
    ThemeManager.publish();
  }

  /**
   * 预览色板：指定皮肤 + 指定深浅模式下的生效调色板，不改全局状态
   * （「我的」页选择器色板用真实配色画迷你界面——"预览即真实"）
   */
  static previewPalette(skinId: string, dark: boolean): ThemePalette {
    const id: string = resolveSkinId(skinId);
    return ThemePalette.withSkin(ThemePalette.basePalette(dark),
      skinOverrideFor(ThemeManager.skinMap, id, dark), dark);
  }

  /** 系统深色变化（mediaquery 监听喂入）：仅跟随系统模式生效 */
  static onSystemDarkChange(systemDark: boolean): void {
    ThemeManager.systemDark = systemDark;
    if (ThemeManager.mode === THEME_MODE_SYSTEM) {
      ThemeManager.publish();
    }
  }

  /** 按当前皮肤重算生效调色板（原版皮肤 = 覆盖段 undefined = 原样沿用基础调色板） */
  private static applySkin(): void {
    ThemePalette.applySkinOverrides(
      skinOverrideFor(ThemeManager.skinMap, ThemeManager.skin, false),
      skinOverrideFor(ThemeManager.skinMap, ThemeManager.skin, true));
  }

  /** 读 rawfile 文本：文件缺失/读取失败返回空串（调用方按空配置降级） */
  private static readRawFileText(context: common.Context, name: string): string {
    try {
      const raw: Uint8Array = context.resourceManager.getRawFileContentSync(name);
      return new util.TextDecoder('utf-8').decodeToString(raw);
    } catch (error) {
      const err: BusinessError = error as BusinessError;
      hilog.warn(0x0000, TAG, `read rawfile ${name} failed, code: ${err.code}, msg: ${err.message}`);
      return '';
    }
  }

  private static publish(): void {
    const dark: boolean = ThemeManager.mode === THEME_MODE_DARK ? true
      : ThemeManager.mode === THEME_MODE_LIGHT ? false : ThemeManager.systemDark;
    if (dark !== ThemeManager.isDark) {
      ThemeManager.isDark = dark;
      AppStorage.setOrCreate(KEY_THEME_IS_DARK, dark);
    }
    //发布计数递增：切皮肤不改变深浅时 themeIsDark 不动，组件凭 'paletteEpoch' 变化保证重着色
    ThemeManager.epoch += 1;
    AppStorage.setOrCreate(KEY_PALETTE_EPOCH, ThemeManager.epoch);
  }
}
