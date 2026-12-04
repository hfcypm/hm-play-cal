# hm-play-cal

基于 HarmonyOS（ArkTS / Stage 模型）的个人实践应用：wanandroid 内容浏览（博文 / 项目 / 体系）+ 登录态管理 + 玻璃拟态主题 UI。

## 技术栈

- ArkTS（Stage 模型），`compatibleSdkVersion 5.0.0(12)`，DevEco Studio / hvigor 构建
- 网络层：自研 `network` HAR（HttpClient + 拦截器链：cookie 注入、日志、重试）
- 状态管理：ArkUI V1（`@State` / `@ObjectLink` / `@Observed` / `@StorageProp`）
- 存储：`@kit.ArkData` Preferences（`main_store` 单实例，封装见 `common/Prefs.ets`）
- 测试：`@ohos/hypium` 本地单元测试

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
`HttpResponse`、`HttpError` / `HttpErrorKind`、`LoggingInterceptor` / `RetryInterceptor` / `HeaderInterceptor`。

## 架构

分层单向依赖：`pages → play(页面) → components(通用组件) → viewmodel → data(仓库/加载器/模型) → common(基础设施)`。

```
entry/src/main/ets/
├── entryability/          # UIAbility 入口：启动初始化链（Prefs → Theme → UserManager）
├── pages/
│   └── PlayHM.ets         # 唯一 @Entry 页面：Navigation + Tabs + 悬浮胶囊底栏
├── play/                  # 各 tab 页面与 NavDestination 二级页
│   ├── HomePage / Project / System / Mine / Official   # 五个 tab 页
│   ├── TreeDetail / WebDetail / WanLogin / WanRegister # 二级页（router_map 注册）
├── components/            # 跨页面复用组件
│   ├── ListStateViews     # 列表加载态/错误态/footer 三态槽位/底部留白（四列表页共用）
│   ├── ArticleCard        # 文章卡片（首页与体系详情共用）
│   ├── CircleIconButton   # 玻璃圆形图标按钮（各二级页顶栏共用）
│   ├── AuthTextInput      # 登录/注册表单输入框
│   ├── PowerWebView       # Web 容器：进度条/自绘滚动条/错误重试
│   └── ScrollBarIndicatorView
├── viewmodel/             # @Observed VM：分页游标、竞态守卫（generation）、IDataSource
│   └── DataChangeNotifier # LazyForEach 监听器注册与变化通知（组合复用）
├── data/                  # 仓库层：DTO → UI 模型转换唯一发生地，业务失败抛 HttpError
│   ├── ArticleLoader / ArticleMapper   # 首页文章取页器 + 共享转换器（分页缓冲在 common/PagedBuffer）
│   ├── BannerRepository / Article / Banner / WanResult ...
│   ├── project/  Tree/  user/          # 各业务域仓库与 DTO
└── common/                # 基础设施
    ├── AppConfig          # 环境配置收口：baseUrl/超时/重试/日志开关（发版前关日志！）
    ├── ApiClient          # wanClient 单例（拦截器链：cookie → 日志(可关) → 重试）
    ├── CookieInterceptor / CookieMerger  # cookie 接管：拦截器 + 可单测的合并纯函数
    ├── Prefs              # Preferences 封装（init 后同步取值，失败降级默认值）
    ├── ThemeManager       # 三态主题（跟随系统/浅色/深色）+ rawfile 调色板 + AppStorage 发布
    ├── UserManager        # 登录态唯一事实来源：restore/login/register/logout → AppStorage 发布
    ├── PlayTabConfig      # rawfile/play_tabs.json 驱动的页签配置
    ├── PagedBuffer        # 通用分页缓冲器（泛型纯逻辑，取页器注入，可单测）
    ├── Routes             # 路由名注册表（与 router_map.json 对应，杜绝散字面量）
    ├── Dimens             # 全局尺寸常量（底栏/footer 高度等跨页耦合值）
    ├── ErrorText          # 错误展示文案收口：详情进日志，界面展示多语言通用文案
    └── StatusBarUtil / NoopInterceptor
```

### 关键机制

- **登录态**：`UserManager` 单例是唯一事实来源；登录后发布 AppStorage（`wanLogged`/`wanUser`），
  Mine 页 `@StorageProp` 订阅即时刷新；cookie 由 `CookieInterceptor` 接管（logout 响应置空值自动清理）。
- **竞态守卫**：所有分页 VM 持有 `generation` 代际计数——`refresh` 使代际 +1，交错的旧代际
  迟到响应（loadMore/refresh）一律丢弃；分页缓冲器为各 VM 独占实例，不跨列表共享。
- **主题**：三态模式持久化于 Preferences；调色板启动时从 `rawfile/theme_palette.json` 装载
  （缺失字段逐级回落内置默认）；`isDark` 经 AppStorage（`themeIsDark`）发布，组件 `@StorageProp` 订阅。
- **错误展示**：列表类错误统一走 `errorDisplayText`（多语言通用文案 + 日志留痕）；
  登录/注册保留服务端 `errorMsg` toast（对用户有具体业务含义）。

## 构建与运行

1. DevEco Studio 打开本目录；
2. 按上文准备 `network.har`；
3. `Build → Build Hap(s)` 或直接运行到模拟器/真机；
4. 签名：仓库不提交签名材料（`signingConfigs` 为空），真机运行请在
   `File → Project Structure → Signing Configs` 勾选自动签名，由 IDE 生成本地签名配置。

## 测试

本地单元测试（纯逻辑，无需设备）：`entry/src/test/`

- `CookieMerger.test`：set-cookie 合并语义（覆盖/删除/畸形行/序列化）
- `UserModel.test`：User JSON 往返、防御性反序列化、DTO 扁平化
- `PagedBuffer.test`：分页缓冲器跨页补拉、到底封口、空页防御、reset

运行方式：DevEco Studio 中右键 `entry/src/test` → `Run Tests`，
或 hvigor 命令 `hvigorw test`。VM 竞态守卫与 UI 交互逻辑需真机/模拟器手动验证
（`entry/src/ohosTest/` 预留仪器化测试）。

## 开发约定

- **新增页面路由**：`router_map.json` 加一条 + `common/Routes.ets` 加一个常量，页面内禁止裸写路由名字符串。
- **新增底 tab**：`rawfile/play_tabs.json` 加一条 + `media` 放单色 SVG + `PlayTabConfig` 两个注册表各加一行 + `PlayHM.TabPageBuild` 加分支。
- **网络配置**：baseUrl/超时/重试只改 `common/AppConfig.ets`；**发版前 `NETWORK_LOG_ENABLED` 必须置 false**（日志可能含 cookie）。
- **分页列表**：复用 `PagedBuffer` + `ListStateViews` + VM 的 generation 守卫模式，不要新造轮子。
- **UI 模型转换**：DTO → UI 模型的转换只发生在 data 层（如 `ArticleMapper.mapArticle`）。
- 修改代码后无需执行 `devecocli build` 重新构建验证，除非明确要求构建/运行（见 AGENTS.md）。

## 已知限制 / 待办

- `Official`（公众号）页为占位实现；
- `network` HAR 未收进仓库（见"构建前置条件"）；
- 数据层兜底文案（如"匿名作者"）与部分服务端错误信息仍为中文，未全量 i18n；
- WebView 对任意文章外链开放 `fileAccess`/混合内容，如需收紧可在 `PowerWebView` 按域名白名单处理。
