import { webview } from '@kit.ArkWeb';
import { PowerWebView } from '../components/PowerWebView';
import { setStatusBar } from '../common/StatusBarUtil';

/**
 * Web 详情页（NavDestination，router_map 注册为 WebDetail）：
 * - 顶栏：左上角玻璃圆钮返回 + 居中标题（列表页带来）+ 右上角三圆点菜单钮
 * - 菜单（bindPopup 磨砂卡片）：刷新页面 / 字号 小·中·大（textZoomRatio 调整网页字体）
 * - 内容：PowerWebView 加载文章链接，内置进度条与错误重试
 * - 返回拦截：系统返回/手势优先回退网页历史，无历史才退出详情页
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
  //字号档位表：小 90 / 中 100（默认）/ 大 120
  fontOptions: FontSizeOption[] = [
    new FontSizeOption('小', 90),
    new FontSizeOption('中', 100),
    new FontSizeOption('大', 120)
  ];

  aboutToAppear(): void {
    setStatusBar(this.getUIContext(), '#FFFFFF', '#000000');
  }

  build() {
    NavDestination() {
      Column() {
        //顶栏：白色底 + 底部发丝线；左右对称圆钮保证标题绝对居中
        Row() {
          Stack() {
            Image($r('app.media.ic_back'))
              .width(18)
              .height(18)
              .fillColor('#333333');
          }
          .width(36)
          .height(36)
          .borderRadius(18)
          .backgroundColor('rgba(240,243,248,0.90)')
          .border({ width: 0.5, color: 'rgba(0,0,0,0.04)' })
          .onClick(() => {
            this.navPathStack.pop();
          });

          Text(this.pageTitle)
            .fontSize(16)
            .fontWeight(FontWeight.Medium)
            .fontColor('#333333')
            .maxLines(1)
            .margin({ left: 10, right: 10 })
            .textOverflow({ overflow: TextOverflow.Ellipsis })
            .textAlign(TextAlign.Center)
            .layoutWeight(1);

          //右上角三圆点：点击弹出磨砂卡片菜单（刷新 + 字号调节）
          Stack() {
            Image($r('app.media.ic_more'))
              .width(18)
              .height(18)
              .fillColor('#333333');
          }
          .width(36)
          .height(36)
          .borderRadius(18)
          .backgroundColor('rgba(240,243,248,0.90)')
          .border({ width: 0.5, color: 'rgba(0,0,0,0.04)' })
          .bindPopup(this.menuVisible, {
            builder: this.MenuBuilder(),
            placement: Placement.BottomRight,
            popupColor: Color.Transparent,
            enableArrow: false,
            autoCancel: true
          })
          .onClick(() => {
            this.menuVisible = !this.menuVisible;
          });
        }
        .height(56)
        .width('100%')
        .padding({ left: 12, right: 12 })
        .backgroundColor('#FFFFFF')
        .border({ width: { bottom: 0.5 }, color: { bottom: '#EBEEF4' } });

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
    .backgroundColor('#F1F4F9')
    .onReady((ctx: NavDestinationContext) => {
      this.navPathStack = ctx.pathStack;
      const param: WebDetailParam = ctx.pathInfo.param as WebDetailParam;
      this.pageUrl = param.url;
      this.pageTitle = param.title;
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

  //弹出菜单：磨砂圆角卡片，刷新 + 字号三档
  @Builder
  MenuBuilder() {
    Column() {
      Row({ space: 10 }) {
        Image($r('app.media.ic_refresh'))
          .width(16)
          .height(16)
          .fillColor('#333333');
        Text('刷新')
          .fontSize(14)
          .fontColor('#333333');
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
        .color('#F0F2F6')
        .margin({ left: 14, right: 14 });

      ForEach(this.fontOptions, (option: FontSizeOption) => {
        Row() {
          Text(option.label)
            .fontSize(14)
            .fontColor('#333333');
          Blank();
          if (this.fontScale === option.scale) {
            Image($r('sys.media.ohos_ic_public_ok'))
              .width(16)
              .height(16)
              .fillColor('#E8423F');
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
    //磨砂卡片三件套：近实底 + 材质模糊 + 高光描边 + 悬浮投影
    .backgroundColor('rgba(255,255,255,0.96)')
    .backgroundBlurStyle(BlurStyle.COMPONENT_THIN)
    .border({ width: 0.5, color: 'rgba(255,255,255,0.80)' })
    .shadow({ radius: 24, color: 'rgba(50,65,90,0.18)', offsetY: 6 });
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
  label: string;
  scale: number;

  constructor(label: string, scale: number) {
    this.label = label;
    this.scale = scale;
  }
}
