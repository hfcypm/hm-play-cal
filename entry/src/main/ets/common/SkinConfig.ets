/**
 * 节日皮肤配置（纯逻辑、无平台依赖，可本地单元测试）：
 * 同步自 next-play-hm「节日皮肤（6 套）」功能——Web 端以 cookie 'app_skin' 持久化，
 * 本端以 Preferences 同名键持久化；皮肤 id 与配色语义对齐（rawfile/skin_palettes.json，
 * 由 Web 端 skins.css 的 --pal-* token 1:1 映射而来）。
 * - 'none' = 原版（不覆盖任何调色板字段）
 * - 非法 id（被篡改/旧版本持久化值）一律回落原版（resolveSkinId）
 * - 皮肤与主题三态（跟随系统/浅色/深色）正交叠加：每套皮肤各有 light/dark 两段覆盖
 * - 新增皮肤三件套：SKIN_IDS 加 id + skin_palettes.json 加 light/dark 两段 + zh/en 文案各两条
 */

/** 单段调色板覆盖：只列需要覆盖的字段，缺失字段逐字段回落基础调色板（与 theme_palette.json 段同形） */
export interface PaletteOverrideRaw {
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

/** 单套皮肤配置：light/dark 两段覆盖（各段可缺省，缺省段沿用基础调色板） */
export interface SkinOverridePair {
  light?: PaletteOverrideRaw;
  dark?: PaletteOverrideRaw;
}

/** 原版皮肤 id：不覆盖任何字段 */
export const SKIN_NONE: string = 'none';

/** 全部可选皮肤 id（「我的」页选择器展示顺序，'none' 固定第一；与 Web 端 APP_SKINS 一致） */
export const SKIN_IDS: string[] = [
  'none',
  'spring-festival',
  'christmas',
  'halloween',
  'mid-autumn',
  'qixi',
  'duanwu'
];

/** 校验皮肤 id：非法值（被篡改/旧版本持久化数据）一律回落原版 */
export function resolveSkinId(value: string): string {
  return SKIN_IDS.indexOf(value) >= 0 ? value : SKIN_NONE;
}

/** 宽松对象判定：非 undefined/null、非数组的 object（JSON 反序列化结果防御用） */
function isPlainObject(value: Object | undefined): boolean {
  return value !== undefined && value !== null && typeof value === 'object' && !Array.isArray(value);
}

/**
 * 解析 skin_palettes.json 文本：返回 id → 配置段映射。
 * 损坏 JSON / 非对象顶层 / 非法条目静默跳过（整体失败 = 空表，所有皮肤退化为原版，不崩溃）
 */
export function parseSkinConfig(text: string): Map<string, SkinOverridePair> {
  const map: Map<string, SkinOverridePair> = new Map<string, SkinOverridePair>();
  if (text === '') {
    return map;
  }
  try {
    const parsed: Object = JSON.parse(text) as Object;
    if (!isPlainObject(parsed)) {
      return map;
    }
    const record: Record<string, Object> = parsed as Record<string, Object>;
    for (const key of Object.keys(record)) {
      const entry: Object = record[key];
      if (!isPlainObject(entry)) {
        continue;
      }
      const pair: SkinOverridePair = entry as SkinOverridePair;
      const lightOk: boolean = isPlainObject(pair.light);
      const darkOk: boolean = isPlainObject(pair.dark);
      if (!lightOk && !darkOk) {
        continue;
      }
      map.set(key, {
        light: lightOk ? pair.light : undefined,
        dark: darkOk ? pair.dark : undefined
      });
    }
  } catch (error) {
    //损坏 JSON：返回空表（所有皮肤退化为原版）
    return new Map<string, SkinOverridePair>();
  }
  return map;
}

/** 取指定皮肤 + 指定深浅模式的覆盖段：原版/未配置/缺段 → undefined（调用方回落基础调色板） */
export function skinOverrideFor(map: Map<string, SkinOverridePair>, skinId: string,
  dark: boolean): PaletteOverrideRaw | undefined {
  if (skinId === SKIN_NONE) {
    return undefined;
  }
  const pair: SkinOverridePair | undefined = map.get(skinId);
  if (pair === undefined) {
    return undefined;
  }
  return dark ? pair.dark : pair.light;
}
