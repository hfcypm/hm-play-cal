import { describe, it, expect } from '@ohos/hypium';
import {
  SkinOverridePair,
  PaletteOverrideRaw,
  SKIN_NONE,
  resolveSkinId,
  parseSkinConfig,
  skinOverrideFor
} from '../main/ets/common/SkinConfig';
import { ThemePalette } from '../main/ets/common/ThemeManager';

/**
 * 节日皮肤配置单元测试：
 * - id 校验回落（非法值 → 原版，对应 Web 端 resolveSkin 语义）
 * - skin_palettes.json 解析防御（损坏 JSON/非对象/坏条目静默跳过）
 * - 覆盖段选取（原版/未知 id/缺段 → undefined）
 * - 调色板叠加（逐字段覆盖、缺失回落、状态栏跟随 bgTop/深浅前景约定）
 */
export default function skinConfigTests() {
  describe('skinConfigTests', () => {
    it('resolve_valid_id_passes_through', 0, () => {
      expect(resolveSkinId('christmas')).assertEqual('christmas');
      expect(resolveSkinId('spring-festival')).assertEqual('spring-festival');
      expect(resolveSkinId(SKIN_NONE)).assertEqual(SKIN_NONE);
    });

    it('resolve_invalid_falls_back_to_none', 0, () => {
      //被篡改/旧版本持久化值（含大小写不符）一律回落原版
      expect(resolveSkinId('garbage')).assertEqual(SKIN_NONE);
      expect(resolveSkinId('')).assertEqual(SKIN_NONE);
      expect(resolveSkinId('Christmas')).assertEqual(SKIN_NONE);
    });

    it('parse_empty_or_broken_returns_empty_map', 0, () => {
      expect(parseSkinConfig('').size).assertEqual(0);
      expect(parseSkinConfig('{"x":').size).assertEqual(0);
      expect(parseSkinConfig('[1,2]').size).assertEqual(0);
      expect(parseSkinConfig('"text"').size).assertEqual(0);
    });

    it('parse_valid_entry_extracts_segments', 0, () => {
      const map: Map<string, SkinOverridePair> =
        parseSkinConfig('{"a-fest":{"light":{"accent":"#112233"}}}');
      expect(map.size).assertEqual(1);
      const pair: SkinOverridePair | undefined = map.get('a-fest');
      expect(pair !== undefined).assertTrue();
      const accent: string | undefined = pair !== undefined && pair.light !== undefined
        ? pair.light.accent : undefined;
      expect(accent).assertEqual('#112233');
      //未配置的 dark 段为 undefined（叠加时回落基础调色板）
      expect(pair !== undefined && pair.dark !== undefined).assertFalse();
    });

    it('parse_bad_entries_skipped', 0, () => {
      //light/dark 段不是对象的条目跳过；合法条目保留
      const map: Map<string, SkinOverridePair> =
        parseSkinConfig('{"a":{"light":"x"},"b":{"dark":{"accent":"#fff"}}}');
      expect(map.size).assertEqual(1);
      expect(map.get('a')).assertNull();
      expect(map.get('b') !== undefined).assertTrue();
    });

    it('override_none_and_unknown_return_undefined', 0, () => {
      const map: Map<string, SkinOverridePair> = parseSkinConfig('{"christmas":{"light":{"accent":"#1"}}}');
      //原版永不覆盖
      expect(skinOverrideFor(map, SKIN_NONE, false)).assertNull();
      //未配置 id 回落 undefined
      expect(skinOverrideFor(map, 'qixi', false)).assertNull();
    });

    it('override_dark_flag_selects_segment', 0, () => {
      const map: Map<string, SkinOverridePair> =
        parseSkinConfig('{"x":{"light":{"accent":"#aaaaaa"},"dark":{"accent":"#bbbbbb"}}}');
      const lightOv: PaletteOverrideRaw | undefined = skinOverrideFor(map, 'x', false);
      const darkOv: PaletteOverrideRaw | undefined = skinOverrideFor(map, 'x', true);
      const lightAccent: string | undefined = lightOv !== undefined ? lightOv.accent : undefined;
      const darkAccent: string | undefined = darkOv !== undefined ? darkOv.accent : undefined;
      expect(lightAccent).assertEqual('#aaaaaa');
      expect(darkAccent).assertEqual('#bbbbbb');
    });

    it('withSkin_undefined_raw_returns_base', 0, () => {
      const base: ThemePalette = ThemePalette.light();
      expect(ThemePalette.withSkin(base, undefined, false) === base).assertTrue();
    });

    it('withSkin_partial_override_with_statusbar_follow', 0, () => {
      //浅色内置默认：accent #E8423F、bgMid #F4F6FA、statusBarBg #E3EAF5、statusBarContent #000000
      const base: ThemePalette = ThemePalette.light();
      const raw: PaletteOverrideRaw = { accent: '#c8102e', bgTop: '#fbdcd3' };
      const result: ThemePalette = ThemePalette.withSkin(base, raw, false);
      //显式覆盖字段生效
      expect(result.accent).assertEqual('#c8102e');
      expect(result.bgTop).assertEqual('#fbdcd3');
      //未覆盖字段回落基础调色板
      expect(result.bgMid).assertEqual(base.bgMid);
      expect(result.textPrimary).assertEqual(base.textPrimary);
      //状态栏跟随：bgTop 未显式给 statusBarBg → 跟随新 bgTop；前景色按浅色约定
      expect(result.statusBarBg).assertEqual('#fbdcd3');
      expect(result.statusBarContent).assertEqual('#000000');
    });

    it('withSkin_dark_statusbar_content_white', 0, () => {
      const base: ThemePalette = ThemePalette.dark();
      const raw: PaletteOverrideRaw = { bgTop: '#2a0b0c' };
      const result: ThemePalette = ThemePalette.withSkin(base, raw, true);
      expect(result.statusBarBg).assertEqual('#2a0b0c');
      expect(result.statusBarContent).assertEqual('#FFFFFF');
      //其余字段原样回落
      expect(result.cardBg).assertEqual(base.cardBg);
    });
  });
}
