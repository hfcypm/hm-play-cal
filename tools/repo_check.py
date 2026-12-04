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
print('[1/5] 字符串资源 base ↔ en_US 对齐')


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
print('[2/5] router_map.json ↔ Routes.ets 对应')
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
print('[3/5] .ets 相对 import 解析')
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
print('[4/5] play_tabs.json 页签完整性')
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
print('[5/5] 已删模块残留引用')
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

# ---------- 汇总 ----------
print()
if failures:
    print(f'FAILED: {len(failures)} 项不一致')
    sys.exit(1)
print('PASSED: 全部一致性检查通过')
sys.exit(0)
