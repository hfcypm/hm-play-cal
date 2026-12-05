# hm-play-cal

基于 HarmonyOS（ArkTS / Stage 模型）的个人实践应用：wanandroid 内容浏览（博文 / 项目 / 体系）+ 登录态管理 + 玻璃拟态主题 UI。

## 技术栈

- ArkTS（Stage 模型），`compatibleSdkVersion 5.0.0(12)`，DevEco Studio / hvigor 构建
- 网络层：自研 `network` HAR（HttpClient + 拦截器链：cookie 注入、日志、重试）
- 状态管理：ArkUI V1（`@State` / `@ObjectLink` / `@Observed` / `@StorageProp`）
- 存储：`@kit.ArkData` Preferences（`main_store` 单实例，封装见 `common/Prefs.ets`）
- 测试：`@ohos/hypium` 本地单元测试 + `tools/repo_check.py` 仓库一致性自检

## ⚠️ 构建前置条件：network HAR 依赖

`entry/oh-package.json5` 依赖仓库外的本地网络库产物：

```
"network": "file:../../../base/networklib/network/build/default/outputs/default/network.har"
```

干净环境 clone 后**无法直接构建**。首次搭建请按以下任一方式准备依赖：

1. **本地构建产物**（当前约定）：在 `base/networklib` 工程中构建 network 模块，
   把产出的 `network.har` 放到上述相对路径（即 `~/base/networklib/network/build/default/outputs/default/network.har`）；
2. **建议演进**：把 `network.har` 收进本仓库（如 `entry/libs/network.har`）并改为仓库内相对路径，
   或发布到私有 ohpm 仓库后改为版本号依赖——三选一即可让仓库自包含可构建。

`network` 模块对外 API 面（本仓库实际用到的）：
`HttpClient`（builder：setBaseUrl / setConnectTimeout / setReadTimeout / addInterceptor / build，
实例方法：get / getForObject / post / postFormForObject）、`Interceptor` / `Chain` / `HttpRequest` /
`HttpResponse`、`HttpError` / `HttpErrorKind`、`LoggingInterceptor` / `RetryInterceptor`。

> `common/AppConfig.ets` 的网络日志开关在运行时按当前包**签名类型**自动判定
> （bundleManager `appProvisionType`：debug 签名=开，release/distribution 签名=关），
> 不依赖构建产物生成，无需任何手工配置。

## 架构

分层单向依赖：`pages → play(页面) → components(通用组件) → viewmodel → data(仓库/加载器/模型) → common(基础设施)`。

```
entry/src/main/ets/
├── entryability/          # UIAbility 入口：onCreate 先同步预装载调色板（防首帧闪屏），再走 Prefs → Theme → UserManager 链
├── pages/
│   └── PlayHM.ets         # 唯一 @Entry 页面：Navigation + Tabs + 悬浮胶囊底栏
├── play/                  # 各 tab 页面与 NavDestination 二级页
│   ├── HomePage / Project / System / Mine   # 四个 tab 页
│   └── TreeDetail / WebDetail / WanLogin / WanRegister  # 二级页（router_map 注册）
├── components/            # 跨页面复用组件
│   ├── ListStateViews     # 列表加载态/错误态/footer 三态槽位/底部留白（各列表页共用）
│   ├── ArticleCard        # 文章卡片（首页与体系详情共用）
│   ├── CircleIconButton   # 玻璃圆形图标按钮（各二级页顶栏共用）
│   ├── AuthTextInput      # 登录/注册表单输入框
│   ├── PowerWebView       # Web 容器：进度条/自绘滚动条/错误重试/安全加固
│   ├── GlassTabBar        # 液态玻璃悬浮底栏（iOS 26 风：磨砂+透镜滑块+弹簧果冻+滚动收缩）
│   ├── SkinPickerCard     # 节日皮肤选择器卡片（从 Mine.ets 抽离，含色板预览/注册表）
│   └── ScrollBarIndicatorView
├── viewmodel/             # @Observed VM：分页游标、竞态守卫、IDataSource
│   └── DataChangeNotifier # LazyForEach 监听器注册与变化通知（组合复用）
├── data/                  # 仓库层：DTO → UI 模型转换唯一发生地，业务失败抛 HttpError
│   ├── ArticleLoader / ArticleMapper   # 首页文章取页器 + 共享转换器
│   ├── BannerRepository / Article / Banner / WanResult ...
│   └── project/  tree/  user/          # 各业务域仓库与 DTO
└── common/                # 基础设施
    ├── AppConfig          # 环境配置收口：baseUrl/超时/重试；日志开关按包签名类型自动判定
    ├── AppStorageKeys     # AppStorage 总线键唯一定义处（themeIsDark/paletteEpoch/wanLogged/wanUser），禁裸键
    ├── ApiClient          # wanClient 单例（拦截器链：cookie → 日志(debug) → 重试）
    ├── CookieInterceptor / CookieMerger  # cookie 接管：拦截器 + 合并/过期纯函数（可单测）
    ├── Prefs              # Preferences 封装（init 后同步取值，失败降级默认值）
    ├── ThemeManager       # 三态主题 + 节日皮肤叠加 + rawfile 调色板 + AppStorage 发布
    ├── SkinConfig         # 节日皮肤配置：id 注册/校验 + skin_palettes.json 解析防御（纯逻辑可单测）
    ├── UserManager        # 登录态唯一事实来源：restore/login/register/logout → AppStorage 发布
    ├── PlayTabConfig      # rawfile/play_tabs.json 驱动的页签配置
    ├── PagedBuffer        # 通用分页缓冲器（泛型纯逻辑，取页器注入，可单测）
    ├── GenerationGuard    # 请求代际守卫（纯逻辑，refresh/loadMore 竞态丢弃，可单测）
    ├── Routes             # 路由名注册表（与 router_map.json 对应，杜绝散字面量）
    ├── Dimens             # 全局尺寸常量（底栏/footer 高度等跨页耦合值）
    ├── ErrorText          # 错误展示文案收口：详情进日志，界面展示多语言通用文案
    ├── NoopInterceptor    # 日志关闭时的拦截器占位（保持链结构一致）
    └── StatusBarUtil
tools/
└── repo_check.py          # 仓库一致性自检（9 项，无需 SDK，CI 直接可跑）
```

### 关键机制

- **登录态**：`UserManager` 单例是唯一事实来源；登录后发布 AppStorage（`wanLogged`/`wanUser`），
  Mine 页 `@StorageProp` 订阅即时刷新。
- **cookie 生命周期**：持久化为 JSON 记录 `{name:{value,expiresAt}}`（兼容旧版明文自动迁移）；
  支持 `Max-Age`/`Expires` 过期属性，读取与合并两侧都过滤过期条目；logout 置空值/Max-Age=0 自动删除；
  合并经串行队列执行，杜绝并发读改写丢失更新。
- **竞态守卫**：分页 VM 用 `GenerationGuard`（代际）+ `refreshInFlight`——refresh 使代际 +1，
  交错的旧代际迟到响应一律丢弃；分页缓冲器为各 VM 独占实例，不跨列表共享。
- **主题**：三态模式持久化；调色板启动时从 `rawfile/theme_palette.json` 装载（缺失字段逐级回落内置默认）；
  `isDark` 经 AppStorage 发布，组件 `@StorageProp` 订阅。
- **节日皮肤**：7 套（原版 + 春节/圣诞/万圣节/中秋/七夕/端午），每套 light/dark 两段调色板覆盖，
  与主题三态正交叠加；配色 1:1 同步自 next-play-hm（Web 端 skins.css `--pal-*` token 映射）。
  「我的」页竖排选择器以真实配色画迷你预览（预览即真实），点选全站即时切换、重启保持
  （持久化键 `app_skin` 与 Web 端 cookie 同名；重着色由 `paletteEpoch` 发布计数驱动——
  切皮肤不改变深浅时 `themeIsDark` 不动，组件以 epoch 读取锚点保证刷新）。
- **错误展示**：列表类错误统一走 `errorDisplayText`（多语言通用文案 + 日志留痕）；
  登录/注册保留服务端 `errorMsg` toast（对用户有具体业务含义）。
- **日志安全**：网络请求日志（可能含 cookie 头）由 `AppConfig.NETWORK_LOG_ENABLED` 控制，
  类加载期按包签名类型（bundleManager `appProvisionType`）同步判定——debug 签名开、
  release/distribution 签名关，发布产物天然不带请求日志，杜绝"发版前忘记手动关"。
- **WebView 加固**：`fileAccess(false)`（文章网页无 file:// 正当用途）；导航 scheme 白名单
  仅放行 http/https；`mixedMode(Compatible)` 为老图床兼容性保留（安全权衡已注释说明）。
- **数据备份**：`allowToBackupRestore: false`——Preferences 内含登录 cookie，不随系统备份迁移。

## 构建与运行

1. DevEco Studio 打开本目录；
2. 按上文准备 `network.har`；
3. `Build → Build Hap(s)` 或直接运行到模拟器/真机；
4. 签名：仓库不提交签名材料（`signingConfigs` 为空），真机运行请在
   `File → Project Structure → Signing Configs` 勾选自动签名，由 IDE 生成本地签名配置。

## 测试

**本地单元测试**（纯逻辑，无需设备）：`entry/src/test/`

- `CookieMerger.test`：set-cookie 合并语义 + 过期生命周期（Max-Age/Expires）+ 旧格式迁移
- `UserModel.test`：User JSON 往返、防御性反序列化、DTO 扁平化
- `PagedBuffer.test`：分页缓冲器跨页补拉、到底封口、空页防御、reset
- `GenerationGuard.test`：refresh/loadMore 交错的代际丢弃不变量
- `SkinConfig.test`：皮肤 id 校验回落、配置解析防御、覆盖段选取、调色板叠加与状态栏跟随
- `ArticleMapper.test`：文章 DTO→UI 模型转换（author 兜底链、chapter 拼接）
- `TabBarCollapse.test`：收缩总线（派生阈值/边缘触发/退订/复位，纯逻辑）

运行方式：DevEco Studio 中右键 `entry/src/test` → `Run Tests`。
VM 交互级与 UI 流程测试需仪器化执行（`entry/src/ohosTest/`），当前预留未编写。

**仓库一致性自检**（无需 SDK，任何环境可跑）：

```bash
python3 tools/repo_check.py
```

覆盖：字符串资源 base/en_US 对齐、router_map ↔ Routes 常量对应、相对 import 可解析、
play_tabs 页签配置完整、已删模块死引用。已接入 GitHub Actions（`.github/workflows/ci.yml`）；
完整构建/单测/代码检查需自托管 runner 装 DevEco command-line-tools，工作流中已留注释骨架。

## 发版清单（Release Checklist）

上架前逐项确认：

1. **network HAR** 按"构建前置条件"收编，仓库自包含可构建；
2. **签名**：配置 release 证书与 profile（不入库）；
3. **版本**：`versionCode` +1（严格递增）、`versionName` 语义化版本、打 git tag；
4. **混淆**：按 `entry/obfuscation-rules.txt` 头部清单操作——
   `build-profile.json5` release 段 `obfuscation.enable` 置 true → 保留 nameCache 供后续构建复用 →
   真机回归（登录态持久化依赖 JSON 字段名不变，keep 规则已备好）；
5. **隐私合规**：隐私政策文档 + AGC 隐私标签声明（含 INTERNET 权限用途说明）；
6. **日志**：发布包网络日志由签名检测自动关闭（release/distribution 签名），确认无其它手工常开的日志；
7. 占位功能（原"公众号"页已摘除）不带上架；恢复方法见下节"新增底 tab"。

## 开发约定

- **新增页面路由**：`router_map.json` 加一条 + `common/Routes.ets` 加一个常量，页面内禁止裸写路由名字符串。
- **AppStorage 键**：一律 `AppStorageKeys` 常量（`@StorageProp(KEY_...)` / `AppStorage.setOrCreate(KEY_...)`），
  禁止裸字符串键——`repo_check` 第 7 项白名单校验（裸键/未定义 KEY_ 常量都会 CI 红）；
  组件订阅 KEY_PALETTE_EPOCH 必须配套一处 `const revision = this.paletteEpoch` 渲染锚点（`repo_check` 第 8 项核验）。
- **新增节日皮肤**：`SkinConfig.SKIN_IDS` 加 id + `rawfile/skin_palettes.json` 加 light/dark 两段
  （字段名与 theme_palette.json 同形、16 字段齐全）+ `components/SkinPickerCard.ets` 的
  SKIN_LABELS/SKIN_DESCS 注册表各加一行 + 中英文 string.json 各两条文案。
  三件套一致性与调色板字段齐全性由 `tools/repo_check.py` 第 6 项交叉校验（错配直接 CI 红）。
- **新增底 tab**：`rawfile/play_tabs.json` 加一条 + `media` 放单色 SVG + `PlayTabConfig` 两个注册表各加一行
  + `PlayHM.TabPageBuild` 加分支（`tools/repo_check.py` 会校验四者齐备）。
- **网络配置**：baseUrl/超时/重试只改 `common/AppConfig.ets`；日志开关按包签名自动判定，勿手工常开。
- **分页列表**：复用 `PagedBuffer` + `GenerationGuard` + `ListStateViews` 模式，不要新造轮子。
- **UI 模型转换**：DTO → UI 模型的转换只发生在 data 层（如 `ArticleMapper.mapArticle`）。
- **JSON 映射类**：新增按名映射的 DTO/持久化模型时，同步在 `obfuscation-rules.txt` 补 keep-property-name。
- 修改代码后无需执行 `devecocli build` 重新构建验证，除非明确要求构建/运行（见 AGENTS.md）。

## 已知限制 / 待办

- `network` HAR 未收进仓库（见"构建前置条件"）；
- 图片仅有加载占位（`.alt`），无磁盘缓存与请求取消（需评估 ImageKnife 类库或 network 库扩展 abort 能力）；
- 无崩溃上报/APM（建议接 AGC Crash 服务）、无隐私政策文档；
- 数据层兜底文案（如"匿名作者"）与登录 toast 直显的服务端 errorMsg 仍为中文，未全量 i18n；
- VM 交互级/UI 流程级测试未覆盖（需 ohosTest 仪器化）；
- 状态管理为 V1（@Observed/@StorageProp），新特性可评估 V2（@ObservedV2/@Trace）迁移；
- 单 HAP 全量业务，业务线增多时按 feature 拆 HAR/HSP 模块；
- WebView 仅做 scheme 级收口（域名级白名单会断外链文章正文，按需评估）；
- 节日皮肤的装饰动画层（灯笼/飘雪/蝙蝠等粒子装饰）未同步：Web 端依托 CSS 动画体系，
  ArkTS 端以真实配色选择器 + 全站调色板切换落地核心功能，装饰层后续按需评估。
- 液态玻璃为 ArkUI 近似实现：磨砂/渐变/高光/投影模拟透镜质感，
  非逐像素折射渲染；"随底层内容取色/调色"以主题调色板静态近似；
  弹簧曲线依赖 ArkUI curves.springMotion（行为与 iOS UIKit 弹簧不完全一致）。
