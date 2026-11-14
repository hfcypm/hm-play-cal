import { Article } from '../play/Article';
import { Mine } from '../play/Mine';
import { NetTest } from '../play/NetTest';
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
    new TabItem('网络', $r('sys.media.ohos_ic_public_web')),
  ];

  aboutToAppear(): void {
    //主页基准样式：状态栏白底 + 深色内容（时间/电量图标）
    setStatusBar(this.getUIContext(), '#FFFFFF', '#000000');
  }

  build() {
    //app 主页架构：Navigation 根容器（承载二级页跳转）+ Tabs（底部页签切换）
    Navigation(this.navPathStack) {
      Tabs({ barPosition: BarPosition.End, index: this.selectIndex }) {
        //数据驱动生成 TabContent：结构与 .tabBar 只写一次
        ForEach(this.tabs, (item: TabItem, index: number) => {
          TabContent() {
            this.TabPageBuild(index);
          }
          .tabBar(this.TabBarBuild(index));
        }, (item: TabItem, index: number) => `${item.title}_${index}`);
      }
      .height('100%')
      .barHeight(56)
      //页签切换动画时长（默认 300ms）
      .animationDuration(300)
      //切换动画开始的瞬间更新高亮：弹簧曲线驱动图标缩放/变色，带回弹感
      //springMotion(响应速度, 阻尼比)：阻尼 < 1 会过冲回弹
      .onAnimationStart((index: number, targetIndex: number, extraInfo: TabsAnimationEvent) => {
        this.getUIContext().animateTo({ curve: curves.springMotion(0.3, 0.6) }, () => {
          this.selectIndex = targetIndex;
        });
      })
      //兜底：animationDuration 为 0 时 onAnimationStart 不触发，仅走 onChange
      .onChange((index: number) => {
        this.selectIndex = index;
      });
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
      Article();
    } else if (index === 1) {
      Project();
    } else if (index === 2) {
      Official();
    } else if (index === 3) {
      System();
    } else if (index === 4) {
      Mine();
    } else {
      NetTest();
    }
  }

  //自定义页签：图标 + 文字，选中态由 selectIndex 驱动
  @Builder
  TabBarBuild(index: number) {
    Column({ space: 4 }) {
      Image(this.tabs[index].icon)
        .width(22)
        .height(22)
        .fillColor(this.selectIndex === index ? Color.Red : Color.Gray)
        //选中放大 1.2 倍：配合 onAnimationStart 里的弹簧动画产生回弹效果
        .scale(this.selectIndex === index ? { x: 1.2, y: 1.2 } : { x: 1, y: 1 });
      Text(this.tabs[index].title)
        .fontSize(12)
        .fontColor(this.selectIndex === index ? Color.Red : Color.Gray);
    }
    .width('100%')
    .height('100%')
    .justifyContent(FlexAlign.Center);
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
