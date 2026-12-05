#!/usr/bin/env python3
"""仓库一致性自检（纯 Python，无需 HarmonyOS SDK，可在任意 CI runner 上跑）

检查项：
1. base 与 en_US 字符串资源键完全对齐（缺翻译/多余键都报错）
2. router_map.json 路由名与 common/Routes.ets 常量一一对应（双向）
3. 所有 .ets 的相对 import 都能解析到实际文件（防死代码残留/改名断链）
4. rawfile/play_tabs.json 的每条页签：page 键在 PlayHM.ets 有分发分支、
   title/icon 在 PlayTabConfig.ets 注册表中已注册
5. 代码中不残留已删除模块的引用（Official/NetTest/view//Index 页）

用法：python3 tools/repo_check.py   （退出码 0=全部通过，1=存在失败）
"""
import json
import os
import re
import sys

ROOT = os.path.dirname(os.path.dirname(os.path.abspath(__file__)))
ETS_ROOT = os.path.join(ROOT, 'entry', 'src')
MAIN_ETS = os.path.join(ETS_ROOT, 'main', 'ets')
RES = os.path.join(ETS_ROOT, 'main', 'resources')

failures = []


def fail(msg):
    failures.append(msg)
    print(f'  ✗ {msg}')


def ok(msg):
    print(f'  ✓ {msg}')


def read(path):
    with open(path, encoding='utf-8') as f:
        return f.read()


def strip_json_comments(text):
    # 资源 profile 文件为纯 JSON；保险起见去掉 // 行注释再解析
    return re.sub(r'^\s*//.*$', '', text, flags=re.MULTILINE)


# ---------- 1. 字符串资源对齐 ----------
print('[1/9] 字符串资源 base ↔ en_US 对齐')


def string_keys(path):
    data = json.loads(strip_json_comments(read(path)))
    return {e['name'] for e in data['string']}


base_keys = string_keys(os.path.join(RES, 'base', 'element', 'string.json'))
en_keys = string_keys(os.path.join(RES, 'en_US', 'element', 'string.json'))
missing_en = sorted(base_keys - en_keys)
extra_en = sorted(en_keys - base_keys)
if missing_en:
    fail(f'en_US 缺少键: {missing_en}')
if extra_en:
    fail(f'en_US 多余键: {extra_en}')
if not missing_en and not extra_en:
    ok(f'base/en_US 各 {len(base_keys)} 键对齐')

# ---------- 2. 路由名 ↔ Routes.ets ----------
print('[2/9] router_map.json ↔ Routes.ets 对应')
router_map = json.loads(strip_json_comments(
    read(os.path.join(RES, 'base', 'profile', 'router_map.json'))))
route_names = {e['name'] for e in router_map['routerMap']}
routes_src = read(os.path.join(MAIN_ETS, 'common', 'Routes.ets'))
route_consts = set(re.findall(r"static readonly \w+: string = '([^']+)'", routes_src))
if route_names != route_consts:
    fail(f'路由不一致: router_map={sorted(route_names)} Routes.ets={sorted(route_consts)}')
else:
    ok(f'{len(route_names)} 条路由双向一致')

# ---------- 3. 相对 import 可解析 ----------
print('[3/9] .ets 相对 import 解析')
bad_imports = []
for dirpath, _, files in os.walk(ETS_ROOT):
    for f in files:
        if not f.endswith('.ets'):
            continue
        p = os.path.join(dirpath, f)
        src = read(p)
        for m in re.finditer(r"from\s+'([^']+)'", src):
            imp = m.group(1)
            if imp.startswith('@kit') or imp.startswith('@ohos') or imp == 'network':
                continue
            # BuildProfile.ets 由 hvigor 构建时生成于模块根目录（已 gitignore），源码树中不存在属正常
            if imp.endswith('/BuildProfile') or imp == 'BuildProfile':
                continue
            base = os.path.normpath(os.path.join(dirpath, imp))
            if not (os.path.exists(base + '.ets') or os.path.exists(base + '.ts')
                    or os.path.isdir(base)):
                bad_imports.append(f'{os.path.relpath(p, ROOT)} -> {imp}')
if bad_imports:
    for b in bad_imports:
        fail(f'import 无法解析: {b}')
else:
    ok('全部相对 import 可解析')

# ---------- 4. play_tabs.json ↔ PlayHM 分发 ↔ 注册表 ----------
print('[4/9] play_tabs.json 页签完整性')
tabs = json.loads(read(os.path.join(RES, 'rawfile', 'play_tabs.json')))['tabs']
playhm = read(os.path.join(MAIN_ETS, 'pages', 'PlayHM.ets'))
tabconfig = read(os.path.join(MAIN_ETS, 'common', 'PlayTabConfig.ets'))
for tab in tabs:
    page, title, icon = tab.get('page'), tab.get('title'), tab.get('icon')
    if f"'{page}'" not in playhm:
        fail(f'页签 page="{page}" 在 PlayHM.ets 无分发分支')
    if f"'{title}'" not in tabconfig:
        fail(f'页签 title="{title}" 未在 PlayTabConfig.ets 注册')
    if f"'{icon}'" not in tabconfig:
        fail(f'页签 icon="{icon}" 未在 PlayTabConfig.ets 注册')
if not failures:
    ok(f'{len(tabs)} 个页签配置完整')

# ---------- 5. 已删模块残留引用 ----------
print('[5/9] 已删模块残留引用')
dead_patterns = [
    (r"from\s+'[^']*play/Official'", 'Official 页已移除'),
    (r"from\s+'[^']*play/NetTest'", 'NetTest 已移除'),
    (r"from\s+'[^']*/view/", 'view/ 演示目录已移除'),
    (r"from\s+'[^']*pages/Index'", 'Index 死页已移除'),
    (r"from\s+'[^']*data/ArticleRepository'", 'ArticleRepository 已由 PagedBuffer+ArticleLoader 替代'),
]
found_dead = False
for dirpath, _, files in os.walk(ETS_ROOT):
    for f in files:
        if not f.endswith('.ets'):
            continue
        p = os.path.join(dirpath, f)
        src = read(p)
        for pat, why in dead_patterns:
            if re.search(pat, src):
                fail(f'{os.path.relpath(p, ROOT)}: 残留引用（{why}）')
                found_dead = True
if not found_dead:
    ok('无残留引用')

# ---------- 6. 节日皮肤三件套交叉校验 ----------
print('[6/9] 节日皮肤三件套交叉校验（SKIN_IDS ↔ 调色板 JSON ↔ 选择器注册表 ↔ 双语文案）')
before_6 = len(failures)
skin_cfg = read(os.path.join(MAIN_ETS, 'common', 'SkinConfig.ets'))
m = re.search(r'SKIN_IDS[^=]*=\s*\[([^\]]*)\]', skin_cfg)
skin_ids = re.findall(r"'([^']+)'", m.group(1)) if m else []
skin_all = set(skin_ids)
skin_with_data = skin_all - {'none'}
# 6.1 调色板 JSON：键集合 = SKIN_IDS 去掉原版，且每段 light/dark 的 16 字段与 ThemePalette 同形齐全
palettes = json.loads(read(os.path.join(RES, 'rawfile', 'skin_palettes.json')))
pal_keys = set(palettes.keys())
if pal_keys != skin_with_data:
    fail(f'皮肤注册不一致: SKIN_IDS(去原版)={sorted(skin_with_data)} 调色板JSON={sorted(pal_keys)}')
core_16 = {'bgTop', 'bgMid', 'bgBottom', 'cardBg', 'cardBorder', 'cardShadow',
           'textPrimary', 'textSecondary', 'textTertiary', 'accent', 'idle',
           'pillBg', 'pillShadow', 'barBg', 'barBorder', 'barShadow'}
for sid, pair in palettes.items():
    if not isinstance(pair, dict):
        fail(f'皮肤 {sid}: 配置段不是对象')
        continue
    for seg in ('light', 'dark'):
        seg_keys = set((pair.get(seg) or {}).keys())
        miss = core_16 - seg_keys
        if miss:
            fail(f'皮肤 {sid}.{seg} 缺调色板字段 {sorted(miss)}')
# 6.2 选择器注册表（components/SkinPickerCard.ets）：两个注册表的键集合 = 全部 SKIN_IDS
picker_path = os.path.join(MAIN_ETS, 'components', 'SkinPickerCard.ets')
picker = read(picker_path) if os.path.exists(picker_path) else ''
for reg in ('SKIN_LABELS', 'SKIN_DESCS'):
    m2 = re.search(reg + r'[^=]*=\s*{([^}]*)}', picker)
    keys = set(re.findall(r"'([^']+)'\s*:", m2.group(1))) if m2 else set()
    if keys != skin_all:
        fail(f'{reg} 键 {sorted(keys)} ≠ SKIN_IDS {sorted(skin_all)}')
# 6.3 zh/en string.json：每个皮肤 id 对应两个键（skin_<id: -→_> 及 _desc），附加 title/subtitle
need = {'skin_title', 'skin_subtitle'}
for sid in skin_all:
    flat = 'skin_' + sid.replace('-', '_')
    need.add(flat)
    need.add(flat + '_desc')
for loc in ('base', 'en_US'):
    miss = sorted(need - string_keys(os.path.join(RES, loc, 'element', 'string.json')))
    if miss:
        fail(f'{loc} string.json 缺少皮肤文案键: {miss}')
if len(failures) == before_6:
    ok(f'{len(skin_ids)} 套皮肤三件套一致（调色板 {len(palettes)} 套 × light/dark 16 字段齐全，双语文案齐备）')

# ---------- 7. AppStorage 键白名单 ----------
print('[7/9] AppStorage 键白名单')
known_keys = {'themeIsDark', 'paletteEpoch', 'wanLogged', 'wanUser'}
keys_src = read(os.path.join(MAIN_ETS, 'common', 'AppStorageKeys.ets'))
consts = dict(re.findall(r"export const (\w+): string = '([^']+)';", keys_src))
found_keys = set()
bad_refs = []
for dirpath, _, files in os.walk(ETS_ROOT):
    for f in files:
        if not f.endswith('.ets'):
            continue
        p = os.path.join(dirpath, f)
        src = read(p)
        rel = os.path.relpath(p, ROOT)
        # 7.1 裸字符串键：@StorageProp('x') / AppStorage.setOrCreate('x') 等，一律视为未收口
        for m3 in re.finditer(r"@Storage(?:Prop|Link)\('([^']+)'\)", src):
            bad_refs.append(f'{rel}: @StorageProp(\'{m3.group(1)}\') 裸字符串键，应走 AppStorageKeys 常量')
        for m4 in re.finditer(r"AppStorage\.(?:setOrCreate|get|getOrCreate|delete|link|prop|setAndLink|setAndProp)\('([^']+)'", src):
            bad_refs.append(f'{rel}: AppStorage 调用传裸键 \'{m4.group(1)}\'，应走 AppStorageKeys 常量')
        # 7.2 常量引用：必须是 AppStorageKeys 里已定义的名字，值落入已知白名单
        for m5 in re.finditer(r"(?:@Storage(?:Prop|Link)|AppStorage\.(?:setOrCreate|get|getOrCreate|delete|link|prop|setAndLink|setAndProp))\(([A-Za-z_]\w*)[,)]", src):
            ref = m5.group(1)
            if ref in consts:
                found_keys.add(consts[ref])
            elif ref.startswith('KEY_'):
                bad_refs.append(f'{rel}: 引用了未定义的键常量 {ref}')
            else:
                bad_refs.append(f'{rel}: 键参数 {ref} 既不是 KEY_ 常量也不是裸字面量（禁止）')
for r in bad_refs:
    fail(r)
unknown = sorted(found_keys - known_keys)
if unknown:
    fail(f'未知 AppStorage 键: {unknown}（需入 AppStorageKeys 并登记白名单）')
if not bad_refs and not unknown:
    ok(f'AppStorage 键全部收口（总线键 {sorted(known_keys)}）')

# ---------- 8. paletteEpoch 锚点守恒 ----------
print('[8/9] paletteEpoch 发布计数锚点守恒')
total_members = total_anchors = 0
mismatch = []
for dirpath, _, files in os.walk(ETS_ROOT):
    for f in files:
        if not f.endswith('.ets'):
            continue
        p = os.path.join(dirpath, f)
        src = read(p)
        members = src.count('@StorageProp(KEY_PALETTE_EPOCH)') + src.count("@StorageProp('paletteEpoch')")
        anchors = src.count('const revision: number = this.paletteEpoch;')
        if members != anchors:
            mismatch.append(f'{os.path.relpath(p, ROOT)}: 订阅 {members} ≠ 锚点 {anchors}（切皮肤可能静默不刷新）')
        total_members += members
        total_anchors += anchors
for mm in mismatch:
    fail(mm)
if not mismatch:
    ok(f'{total_members} 处订阅配 {total_anchors} 处 pal() 锚点（切皮肤深浅不变时全站重着色的保障）')

# ---------- 9. 资源引用完整性 ----------
print('[9/9] 资源引用完整性（app.string → string.json / app.media → base/media）')
before_9 = len(failures)
media_stems = set()
media_dir = os.path.join(RES, 'base', 'media')
for fname in os.listdir(media_dir):
    media_stems.add(os.path.splitext(fname)[0])
missing_refs = []
for dirpath, _, files in os.walk(ETS_ROOT):
    for f in files:
        if not f.endswith('.ets'):
            continue
        p = os.path.join(dirpath, f)
        src = read(p)
        for m9 in re.finditer(r"\$r\('([^']+)'\)", src):
            ref = m9.group(1)
            if ref.startswith('app.string.'):
                name = ref[len('app.string.'):]
                if name not in base_keys:
                    missing_refs.append(f'{os.path.relpath(p, ROOT)}: $r 引用了未定义的 app.string.{name}')
            elif ref.startswith('app.media.'):
                name = ref[len('app.media.'):]
                if name not in media_stems:
                    missing_refs.append(f'{os.path.relpath(p, ROOT)}: $r 引用了不存在的 app.media.{name}（base/media 无同名文件）')
            # sys.* 为系统资源，跳过校验
for r in missing_refs:
    fail(r)
if len(failures) == before_9:
    ok('app.string/app.media 引用全部可解析（sys.* 系统资源除外）')

# ---------- 汇总 ----------
print()
if failures:
    print(f'FAILED: {len(failures)} 项不一致')
    sys.exit(1)
print('PASSED: 全部一致性检查通过')
sys.exit(0)
