import { webview } from '@kit.ArkWeb';
import { PowerWebView } from '../components/PowerWebView';
import { setStatusBar } from '../common/StatusBarUtil';
import { ThemeManager, ThemePalette } from '../common/ThemeManager';
import { CircleIconButton } from '../components/CircleIconButton';

import { KEY_PALETTE_EPOCH, KEY_THEME_IS_DARK } from '../common/AppStorageKeys';
/**
 * Web 详情页（NavDestination，router_map 注册为 WebDetail）：
 * - 顶栏：玻璃圆钮返回（公共组件）+ 居中标题（列表页带来）+ 右上三圆点菜单钮
 * - 菜单（bindPopup 磨砂卡片）：刷新页面 / 字号 小·中·大（textZoomRatio 调整网页字体）
 * - 内容：PowerWebView 加载文章链接，内置进度条与错误重试
 * - 返回拦截：系统返回/手势优先回退网页历史，无历史才退出详情页
 * - 顶栏/菜单/错误态配色随主题（深浅色）切换，文案走多语言资源
 */
@Builder
export function WebDetailPageBuilder() {
  WebDetail();
}

@Component
struct WebDetail {
  @State pageTitle: string = '';
  @State pageUrl: string = '';
  //网页字体缩放比：菜单「小/中/大」切换
  @State fontScale: number = 100;
  //三圆点菜单弹层开关
  @State menuVisible: boolean = false;
  navPathStack: NavPathStack = new NavPathStack();
  webController: webview.WebviewController = new webview.WebviewController();
  //主题订阅：顶栏/菜单配色随深浅色切换
  @StorageProp(KEY_THEME_IS_DARK) isDark: boolean = false;
  //主题/皮肤发布计数：ThemeManager 每次切换递增；pal() 读取作渲染依赖锚点，
  //保证切皮肤（深浅不变）时本组件也即时重着色
  @StorageProp(KEY_PALETTE_EPOCH) paletteEpoch: number = 0;
  //字号档位表：小 90 / 中 100（默认）/ 大 120
  fontOptions: FontSizeOption[] = [
    new FontSizeOption($r('app.string.font_size_small'), 90),
    new FontSizeOption($r('app.string.font_size_medium'), 100),
    new FontSizeOption($r('app.string.font_size_large'), 120)
  ];

  aboutToAppear(): void {
    setStatusBar(this.getUIContext(), this.pal().statusBarBg, this.pal().statusBarContent);
  }

  build() {
    NavDestination() {
      Column() {
        //顶栏：主题卡片底色 + 底部发丝线；左右对称圆钮保证标题绝对居中
        Row() {
          CircleIconButton({
            icon: $r('app.media.ic_back'),
            onCircleClick: () => {
              this.navPathStack.pop();
            }
          });

          Text(this.pageTitle)
            .fontSize(16)
            .fontWeight(FontWeight.Medium)
            .fontColor(this.pal().textPrimary)
            .maxLines(1)
            .margin({ left: 10, right: 10 })
            .textOverflow({ overflow: TextOverflow.Ellipsis })
            .textAlign(TextAlign.Center)
            .layoutWeight(1);

          //右上角三圆点：点击弹出磨砂卡片菜单（刷新 + 字号调节）
          CircleIconButton({
            icon: $r('app.media.ic_more'),
            onCircleClick: () => {
              this.menuVisible = !this.menuVisible;
            }
          })
          .bindPopup(this.menuVisible, {
            builder: this.MenuBuilder(),
            placement: Placement.BottomRight,
            popupColor: Color.Transparent,
            enableArrow: false,
            autoCancel: true
          });
        }
        .height(56)
        .width('100%')
        .padding({ left: 12, right: 12 })
        .backgroundColor(this.pal().cardBg)
        .border({ width: { bottom: 0.5 }, color: { bottom: this.pal().cardBorder } });

        //内容区：地址就绪后再挂 PowerWebView，避免空地址初始化 Web
        if (this.pageUrl !== '') {
          PowerWebView({ webUrl: this.pageUrl, webController: this.webController, fontScale: this.fontScale })
            .width('100%')
            .layoutWeight(1);
        } else {
          Column()
            .width('100%')
            .layoutWeight(1);
        }
      }
      .width('100%')
      .height('100%');
    }
    .hideTitleBar(true)
    .backgroundColor(this.pal().bgTop)
    .linearGradient({
      angle: 180,
      colors: [[this.pal().bgTop, 0.0], [this.pal().bgMid, 0.4], [this.pal().bgBottom, 1.0]]
    })
    .onReady((ctx: NavDestinationContext) => {
      this.navPathStack = ctx.pathStack;
      //参数防御：pathInfo.param 为 unknown，先 as 目标类型再 instanceof 收窄；
      //异常跳转无参/错参时收窄失败，保持空地址（内容区留白），不崩溃
      const param: WebDetailParam = ctx.pathInfo.param as WebDetailParam;
      if (param instanceof WebDetailParam) {
        this.pageUrl = param.url;
        this.pageTitle = param.title;
      }
    })
    //系统返回/手势：优先回退网页历史，无历史才退出详情页
    .onBackPressed(() => {
      if (this.webController.accessBackward()) {
        this.webController.backward();
        return true;
      }
      return false;
    });
  }

  //弹出菜单：磨砂圆角卡片，刷新 + 字号三档（配色随主题）
  @Builder
  MenuBuilder() {
    Column() {
      Row({ space: 10 }) {
        Image($r('app.media.ic_refresh'))
          .width(16)
          .height(16)
          .fillColor(this.pal().textPrimary);
        Text($r('app.string.web_refresh'))
          .fontSize(14)
          .fontColor(this.pal().textPrimary);
      }
      .width('100%')
      .height(42)
      .padding({ left: 14, right: 14 })
      .borderRadius(10)
      .onClick(() => {
        this.menuVisible = false;
        this.webController.refresh();
      });

      Divider()
        .color(this.pal().cardBorder)
        .margin({ left: 14, right: 14 });

      ForEach(this.fontOptions, (option: FontSizeOption) => {
        Row() {
          Text(option.label)
            .fontSize(14)
            .fontColor(this.pal().textPrimary);
          Blank();
          if (this.fontScale === option.scale) {
            Image($r('sys.media.ohos_ic_public_ok'))
              .width(16)
              .height(16)
              .fillColor(this.pal().accent);
          }
        }
        .width('100%')
        .height(42)
        .padding({ left: 14, right: 14 })
        .borderRadius(10)
        .onClick(() => {
          this.fontScale = option.scale;
          this.menuVisible = false;
        });
      }, (option: FontSizeOption) => `font_${option.scale}`);
    }
    .width(150)
    .padding(6)
    .borderRadius(16)
    //磨砂卡片：近实底 + 材质模糊 + 发丝描边 + 悬浮投影（同 Mine 页菜单）
    .backgroundColor(this.menuBg())
    .backgroundBlurStyle(BlurStyle.COMPONENT_THIN)
    .border({ width: 0.5, color: this.pal().cardBorder })
    .shadow({ radius: 24, color: this.pal().cardShadow, offsetY: 6 });
  }

  //弹出菜单底色：随主题取近实底（同 Mine 页）
  menuBg(): string {
    return this.isDark ? 'rgba(30,37,56,0.96)' : 'rgba(255,255,255,0.96)';
  }

  pal(): ThemePalette {
    //读取发布计数建立渲染依赖：主题/皮肤切换发布后（epoch+1）本组件重新取色
    const revision: number = this.paletteEpoch;
    return revision >= 0 && this.isDark ? ThemePalette.dark() : ThemePalette.light();
  }
}

/** 路由参数：列表页 pushPath 传入（链接 + 标题） */
export class WebDetailParam {
  url: string;
  title: string;

  constructor(url: string, title: string) {
    this.url = url;
    this.title = title;
  }
}

/** 字号档位 */
export class FontSizeOption {
  label: Resource;
  scale: number;

  constructor(label: Resource, scale: number) {
    this.label = label;
    this.scale = scale;
  }
}
