import { HomePage } from '../play/HomePage';
import { Mine } from '../play/Mine';
import { Official } from '../play/Official';
import { Project } from '../play/Project';
import { System } from '../play/System';
import { curves } from '@kit.ArkUI';
import { setStatusBar } from '../common/StatusBarUtil';

@Entry
@Component
struct PlayHM {
  //主页导航栈：后续从 tab 页 push 二级页面（文章详情等）复用它
  navPathStack: NavPathStack = new NavPathStack();
  //当前选中的页签，驱动 tab 图标/文字高亮
  @State selectIndex: number = 0;
  //页签数据：新增页签只需在这里加一行 + TabPageBuild 里加一个分支
  tabs: TabItem[] = [
    new TabItem('博文', $r('sys.media.ohos_ic_public_clock')),
    new TabItem('项目', $r('sys.media.ohos_ic_public_email')),
    new TabItem('公众号', $r('sys.media.ohos_ic_public_express')),
    new TabItem('体系', $r('sys.media.ohos_ic_public_flight')),
    new TabItem('我', $r('sys.media.ohos_ic_public_phone')),
  ];

  aboutToAppear(): void {
    //主页基准样式：状态栏白底 + 深色内容（时间/电量图标）
    setStatusBar(this.getUIContext(), '#FFFFFF', '#000000');
  }

  build() {
    //app 主页架构：Navigation 根容器 + Stack（内容层 + 悬浮毛玻璃底栏）
    Navigation(this.navPathStack) {
      Stack({ alignContent: Alignment.Bottom }) {
        //内容层：Tabs 满幅，内置 bar 隐藏（barHeight 0），内容从悬浮底栏下方穿过被虚化
        Tabs({ barPosition: BarPosition.End, index: this.selectIndex }) {
          ForEach(this.tabs, (item: TabItem, index: number) => {
            TabContent() {
              this.TabPageBuild(index);
            };
          }, (item: TabItem, index: number) => `${item.title}_${index}`);
        }
        .height('100%')
        //内置 bar 彻底移除（高度归零），TabContent 满幅，内容从悬浮底栏下方穿过被虚化
        .barHeight(0)
        .animationDuration(300)
        //滑动切换：动画起点用弹簧曲线包住 selectIndex 更新，图标缩放带回弹
        .onAnimationStart((index: number, targetIndex: number, extraInfo: TabsAnimationEvent) => {
          this.getUIContext().animateTo({ curve: curves.springMotion(0.3, 0.6) }, () => {
            this.selectIndex = targetIndex;
          });
        })
        .onChange((index: number) => {
          this.selectIndex = index;
        });

        //悬浮胶囊底栏：圆角磨玻璃、整体悬浮于页面底部（不贴边），内容从栏下穿过被虚化
        this.BottomBarBuild();
      }
      .height('100%')
      .width('100%');
    }
    .height('100%')
    .width('100%')
    //主页用不到 Navigation 的标题栏，隐藏其默认占位（hideTitleBar 默认 false）
    .hideTitleBar(true)
    .mode(NavigationMode.Stack);
  }

  //页签内容：按 index 分发到对应页面组件（平级切换，不走路由）
  @Builder
  TabPageBuild(index: number) {
    if (index === 0) {
      HomePage();
    } else if (index === 1) {
      Project();
    } else if (index === 2) {
      Official();
    } else if (index === 3) {
      System();
    } else {
      Mine();
    }
  }

  //iOS 风悬浮胶囊底栏：圆角磨玻璃 + 选择滑块弹簧滑动动画
  @Builder
  BottomBarBuild() {
    Stack({ alignContent: Alignment.Start }) {
      //选择滑块：亮玻璃胶囊叠在底层，translate 随 selectIndex 弹簧滑到选中项下
      //（selectIndex 的更新都包在 animateTo(springMotion) 里，滑块自然继承弹簧曲线）
      Column()
        .width(48)
        .height(48)
        .borderRadius(24)
        .backgroundColor('rgba(255,255,255,0.92)')
        .shadow({ radius: 8, color: 'rgba(50,65,90,0.12)', offsetY: 2 })
        .translate({ x: this.selectIndex * 48 });
      //图标+文字层：选中项变红 + 图标轻放大
      Row() {
        ForEach(this.tabs, (item: TabItem, index: number) => {
          Column({ space: 2 }) {
            Image(item.icon)
              .width(20)
              .height(20)
              .fillColor(this.selectIndex === index ? Color.Red : Color.Gray)
              .scale(this.selectIndex === index ? { x: 1.1, y: 1.1 } : { x: 1, y: 1 });
            Text(item.title)
              .fontSize(10)
              .fontColor(this.selectIndex === index ? Color.Red : Color.Gray);
          }
          .width(48)
          .height(48)
          .justifyContent(FlexAlign.Center)
          .onClick(() => {
            this.getUIContext().animateTo({ curve: curves.springMotion(0.4, 0.7) }, () => {
              this.selectIndex = index;
            });
          });
        }, (item: TabItem, index: number) => `${item.title}_${index}`);
      };
    }
    .height(60)
    .padding(6)
    .borderRadius(30)
    //胶囊磨玻璃：提高壳体不透明度（0.78）让磨砂层主导，避免页面底色透进来重叠；
    //内容从栏下穿过仍被 COMPONENT_REGULAR 模糊虚化，只剩朦胧轮廓
    .backgroundColor('rgba(255,255,255,0.78)')
    .backgroundBlurStyle(BlurStyle.COMPONENT_REGULAR)
    .border({ width: 0.5, color: 'rgba(255,255,255,0.70)' })
    .shadow({ radius: 20, color: 'rgba(50,65,90,0.15)', offsetY: -4 })
    //整体悬浮：距左右 16、距底 12，不贴边；内容从栏体下方穿过被虚化
    .margin({ left: 16, right: 16, bottom: 12 });
  }
}

//页签配置建模：文字 + 图标一起收进一个数据项，配合 ForEach 批量生成 TabContent
class TabItem {
  title: string;
  icon: Resource;

  constructor(title: string, icon: Resource) {
    this.title = title;
    this.icon = icon;
  }
}
