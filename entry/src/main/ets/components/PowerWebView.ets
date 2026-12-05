import { webview } from '@kit.ArkWeb';
import { BusinessError } from '@kit.BasicServicesKit';
import { ScrollBarIndicatorView } from './ScrollBarIndicatorView';
import { ThemeManager, ThemePalette } from '../common/ThemeManager';

import { KEY_PALETTE_EPOCH, KEY_THEME_IS_DARK } from '../common/AppStorageKeys';
/**
 * 增强版 WebView 封装（基于 ArkUI Web 组件）：
 * - 顶部加载进度条：加载中显示（主题色细条），加载完成自动隐藏
 * - 滚动条 + 进度浮标（自绘二合一，见 ScrollBarIndicatorView）：
 *   系统滚动条已隐藏（verticalScrollBarAccess(false)），thumb 与进度浮标由同一张 Canvas、
 *   同一个 percent 画出 → 完全同步（构造保证，无需任何额外同步计算）；
 *   percent 逐帧由 onScroll.yOffset ÷ maxScrollVp 驱动（与网页滚动同源同相）；
 *   分母 maxScrollVp：onPageEnd 播种（px≈vp 一级近似），停滚时 JS 实测校准（同量纲配对）
 * - 主文档加载失败 → 现代风格错误覆盖层（毛玻璃卡片 + 一键重试）
 * - 网页标题变化回调 onTitleChange（使用方可选同步到标题栏）
 * - 能力开关：JS / DOM 存储 / 图片加载 / 双指缩放开启；文件访问关闭（文章网页无需 file:// 能力）；
 *   导航 scheme 白名单仅放行 http/https（拦截 file:/javascript:/data: 等危险跳转）
 * - controller 由使用方创建并传入：页面可直接用它拦截返回键（accessBackward/backward）或主动 refresh
 */
@Component
export struct PowerWebView {
  //目标地址：@Prop 由父组件传入，变化时 Web 重新加载
  @Prop webUrl: string = '';
  //网页字体缩放比（百分比，100=默认）：textZoomRatio 生效
  @Prop fontScale: number = 100;
  //控制器由使用方传入：Web 构造期绑定，页面侧持有同一实例做返回拦截/刷新
  webController: webview.WebviewController = new webview.WebviewController();
  //加载进度 0-100：(0,100) 区间显示顶部进度条
  @State loadProgress: number = 0;
  //主文档加载失败：true 时覆盖错误层
  @State loadFailed: boolean = false;
  //滚动进度浮标：阅读进度百分比（浮点，逐帧驱动）+ 显隐（滚动时出现，停滚 700ms 消失）
  @State scrollBadgeVisible: boolean = false;
  @State scrollPercent: number = 0;
  //页面最大可滚动高度（vp）：onPageEnd 播种、停滚实测校准，是 yOffset→进度换算的分母
  private maxScrollVp: number = 0;
  //最近一帧滚动位置（vp）：停滚实测校准时与 JS 进度配对
  private lastYOffset: number = 0;
  //停滚隐藏任务句柄
  private hideBadgeTask: number = -1;
  //网页标题变化回调（可选）
  onTitleChange?: (title: string) => void;
  //主题订阅：进度条/错误覆盖层配色随深浅色切换
  @StorageProp(KEY_THEME_IS_DARK) isDark: boolean = false;
  //主题/皮肤发布计数：ThemeManager 每次切换递增；pal() 读取作渲染依赖锚点，
  //保证切皮肤（深浅不变）时本组件也即时重着色
  @StorageProp(KEY_PALETTE_EPOCH) paletteEpoch: number = 0;

  aboutToDisappear(): void {
    //组件销毁清理：取消待执行的停滚隐藏任务，避免销毁后回调触发
    if (this.hideBadgeTask >= 0) {
      clearTimeout(this.hideBadgeTask);
      this.hideBadgeTask = -1;
    }
  }

  build() {
    Stack() {
      Web({ src: this.webUrl, controller: this.webController })
        .width('100%')
        .height('100%')
        //常用能力：JS 执行 / DOM 存储 / 图片加载 / 双指缩放
        .javaScriptAccess(true)
        .domStorageAccess(true)
        //文件访问关闭：内容源是任意外链文章，file:// 能力是纯攻击面，网页阅读场景无正当用途
        .fileAccess(false)
        .imageAccess(true)
        .onlineImageAccess(true)
        .zoomAccess(true)
        //混合内容：https 页面兼容加载 http 资源（老站点图床多为 http）。
        //安全权衡：mixedMode 影响的是网页资源展示而非应用本体安全，为老文章图床兼容性保留；
        //若收紧可改 MixedMode.None（http 图片将不显示）
        .mixedMode(MixedMode.Compatible)
        //隐藏系统竖向滚动条：滚动条改由 ScrollBarIndicatorView 自绘（与进度浮标同源同步）
        .verticalScrollBarAccess(false)
        //网页字体缩放：整数百分比，100 为默认大小
        .textZoomRatio(this.fontScale)
        //主文档开始加载：清错误态、进度归零、浮标与校准状态复位（新页面高度不同）
        .onPageBegin((_event: OnPageBeginEvent) => {
          this.loadFailed = false;
          this.loadProgress = 0;
          this.scrollPercent = 0;
          this.scrollBadgeVisible = false;
          this.maxScrollVp = 0;
          this.lastYOffset = 0;
        })
        .onProgressChange((event: OnProgressChangeEvent) => {
          this.loadProgress = event.newProgress;
        })
        .onTitleReceive((event: OnTitleReceiveEvent) => {
          if (this.onTitleChange !== undefined) {
            this.onTitleChange(event.title);
          }
        })
        //只拦主文档错误：子资源（图片/脚本）失败不影响页面展示
        .onErrorReceive((event: OnErrorReceiveEvent) => {
          if (event.request.isMainFrame()) {
            this.loadFailed = true;
          }
        })
        //导航 scheme 白名单：仅放行 http/https，拦截 file:/javascript:/data: 等危险跳转
        //（回调参数为 WebResourceRequest，返回 true = 中止本次加载。域名级白名单会断掉
        //外链文章正文，故只做 scheme 级收口；叠加 fileAccess(false) 后文件系统路径彻底不可达）
        .onOverrideUrlLoading((request: WebResourceRequest) => {
          const url: string = request.getRequestUrl();
          return !(url.startsWith('http://') || url.startsWith('https://'));
        })
        //主文档加载完成：播种分母（px≈vp 一级近似），顶起手第一甩也有分母可驱动
        .onPageEnd((_event: OnPageEndEvent) => {
          this.seedMaxScroll();
        })
        //滚动中：逐帧驱动浮标（内部做停滚延时隐藏 + JS 低频校准节流）
        .onScroll((event: OnScrollEvent) => {
          this.onWebScroll(event.yOffset);
        });

      //顶部进度条：加载期间顶在 Web 左上角（颜色随主题）
      if (this.loadProgress > 0 && this.loadProgress < 100) {
        Progress({ value: this.loadProgress, total: 100, type: ProgressType.Linear })
          .width('100%')
          .height(2)
          .color(this.pal().accent)
          .backgroundColor(this.pal().cardBorder)
          .position({ x: 0, y: 0 });
      }

      //自绘滚动条 + 进度浮标（Canvas 二合一覆盖层，触摸透传）：
      //percent 逐帧驱动（与网页滚动同相），thumb 与浮标同一次重绘 → 完全同步
      ScrollBarIndicatorView({
        percent: this.scrollPercent,
        visible: this.scrollBadgeVisible,
        maxScrollVp: this.maxScrollVp
      })

      //错误覆盖层：整页盖住 Web，毛玻璃卡片 + 重试
      if (this.loadFailed) {
        this.ErrorOverlay();
      }
    }
    .width('100%')
    .height('100%');
  }

  //滚动回调：显隐管理 + 逐帧驱动进度
  private onWebScroll(yOffset: number): void {
    this.scrollBadgeVisible = true;
    //停滚 700ms 隐藏指示器：每次滚动续期；隐藏时实测一次分母（静止快照配对最准，懒加载增高也随停滚收敛）
    if (this.hideBadgeTask >= 0) {
      clearTimeout(this.hideBadgeTask);
    }
    this.hideBadgeTask = setTimeout(() => {
      this.scrollBadgeVisible = false;
      this.hideBadgeTask = -1;
      this.measureMaxScroll();
    }, 700);

    this.lastYOffset = yOffset;
    //逐帧进度：yOffset 与网页滚动同源同相；thumb 与浮标由 Canvas 用同一 percent 画出，天然完全同步
    if (this.maxScrollVp > 0) {
      const percent: number = yOffset * 100 / this.maxScrollVp;
      this.scrollPercent = percent < 0 ? 0 : (percent > 100 ? 100 : percent);
    }
  }

  //停滚实测分母：JS 求当前阅读进度，与 lastYOffset 同为静止快照 → 配对得精确 maxScrollVp
  //（yOffset 是 vp、percent 无量纲，同量纲配对规避 CSS px 与 vp 的换算；滚动中不测，快照无错位）
  //注意：runJavaScript 的 Promise 结果是 JSON 序列化文本——JS 返回字符串会带引号（'"45"'），
  //Number() 解析成 NaN；必须直接返回数字，回来才是 "45.3" 这样的纯数字文本
  private measureMaxScroll(): void {
    const script: string = '(function(){'
      + 'const se=document.scrollingElement||document.documentElement;'
      + 'const b=document.body;'
      + 'const h=Math.max(se.scrollHeight,b?b.scrollHeight:0);'
      + 'const max=h-window.innerHeight;'
      + 'const y=se.scrollTop||window.scrollY||0;'
      + 'const p=max>0?(y/max*100):0;'
      + 'return Math.round(p*10)/10;'
      + '})()';
    this.webController.runJavaScript(script)
      .then((result: string) => {
        const percent: number = Number(result);
        //范围校验：页面未就绪等异常结果（NaN）被区间挡下；深度 <5% 时配对比值噪声大，留播种值即可
        if (percent >= 5 && percent <= 100 && this.lastYOffset > 0) {
          this.maxScrollVp = this.lastYOffset * 100 / percent;
          //静止无新帧：用新分母立即重算一次显示进度
          const display: number = this.lastYOffset * 100 / this.maxScrollVp;
          this.scrollPercent = display < 0 ? 0 : (display > 100 ? 100 : display);
        }
      })
      .catch((_error: BusinessError) => {
        //页面未就绪时 runJavaScript 会抛错：静默忽略，下次停滚重试
      });
  }

  //播种分母：JS 取页面最大可滚动高度（px），按 px≈vp 一级近似当 vp 用。
  //移动端 viewport 页 CSS px≈vp 成立；精确 vp 值随后被停滚实测校准覆盖。
  //不播种的话，页面顶起手第一甩时分母未知，指示器无进度可驱动
  private seedMaxScroll(): void {
    const script: string = '(function(){'
      + 'const se=document.scrollingElement||document.documentElement;'
      + 'const b=document.body;'
      + 'const h=Math.max(se.scrollHeight,b?b.scrollHeight:0);'
      + 'return Math.max(0,Math.round(h-window.innerHeight));'
      + '})()';
    this.webController.runJavaScript(script)
      .then((result: string) => {
        const maxPx: number = Number(result);
        //只在分母仍未知时播种：不覆盖已被低速校准精确化的值
        if (maxPx > 0 && this.maxScrollVp <= 0) {
          this.maxScrollVp = maxPx;
        }
      })
      .catch((_error: BusinessError) => {
        //页面未就绪时静默忽略：退回首次低速校准，无播种也能工作
      });
  }

  @Builder
  ErrorOverlay() {
    Column({ space: 16 }) {
      Column({ space: 6 }) {
        Text($r('app.string.web_load_failed'))
          .fontSize(16)
          .fontWeight(FontWeight.Medium)
          .fontColor(this.pal().textPrimary);
        Text($r('app.string.web_load_failed_hint'))
          .fontSize(13)
          .fontColor(this.pal().textTertiary);
      }
      .alignItems(HorizontalAlign.Center);

      Button($r('app.string.web_retry'))
        .fontSize(14)
        .fontColor(Color.White)
        .backgroundColor(this.pal().accent)
        .borderRadius(20)
        .padding({ left: 24, right: 24, top: 8, bottom: 8 })
        .onClick(() => {
          this.loadFailed = false;
          this.webController.refresh();
        });
    }
    .width('100%')
    .height('100%')
    .justifyContent(FlexAlign.Center)
    .backgroundColor(this.pal().bgMid);
  }

  pal(): ThemePalette {
    //读取发布计数建立渲染依赖：主题/皮肤切换发布后（epoch+1）本组件重新取色
    const revision: number = this.paletteEpoch;
    return revision >= 0 && this.isDark ? ThemePalette.dark() : ThemePalette.light();
  }
}

