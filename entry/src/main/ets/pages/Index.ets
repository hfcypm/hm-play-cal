//容器页面：Tabs 页签容器，顶部指示器切换，TabContent 原生懒加载
import { CalculatorView } from '../view/CalculatorView';
import { PixelConvertView } from '../view/PixelConvertView';
import { ProvinceCityView } from '../view/ProvinceCityView';
import { LuckyDraw } from '../view/LuckyDraw';
import { TodoListView } from '../view/TodoListView';
import { GoalManagerView } from '../view/GoalManagerView';
import { SwiperView } from '../view/SwiperView';
import { NavPathStackContainerPage } from '../view/nav/NavPathStackContainerPage';

@Entry
@Component
struct Index {
  //当前选中的页签下标，驱动自定义页签高亮
  @State currentIndex: number = 0;
  //tabs列表
  private tabs: string[] = ['计算器', '像素转换', '省市联动', '幸运抽奖', '待做列表', '目标管理', '轮播图', '导航页'];

  //自定义页签样式：文字 + 底部指示条
  @Builder
  TabBarBuilder(title: string, index: number) {
    Column({ space: 4 }) {
      Text(title)
        .fontSize(16)
        .fontWeight(this.currentIndex === index ? FontWeight.Bold : FontWeight.Normal)
        .fontColor(this.currentIndex === index
          ? $r('sys.color.ohos_id_color_activated')
          : $r('sys.color.ohos_id_color_text_primary'));

      //指示条：选中才显示
      Divider()
        .strokeWidth(2)
        .color(this.currentIndex === index
          ? $r('sys.color.ohos_id_color_activated')
          : Color.Transparent)
        .width(this.currentIndex === index ? 24 : 0);
    }
    .width(80) //固定页签宽度，不再撑满等分
    .height('100%')
    .justifyContent(FlexAlign.Center);
  }

  //页签内容：仅作为 TabContent 的孩子，由 Tabs 懒加载调度
  @Builder
  TabContentView(index: number) {
    Column() {
      if (index === 0) {
        CalculatorView();
      } else if (index === 1) {
        PixelConvertView();
      } else if (index === 2) {
        ProvinceCityView();
      } else if (index === 3) {
        LuckyDraw();
      } else if (index === 4) {
        TodoListView();
      } else if (index === 5) {
        GoalManagerView();
      } else if (index === 6) {
        SwiperView();
      } else {
        NavPathStackContainerPage();
      }
    }
    .width('100%')
    .height('100%')
    .padding({ left: 20, right: 20, top: 12 });
  }

  build() {
    //Stack 叠层：页签栏分割线属于"栏"本身，固定不动，不随内容滑动
    Stack({ alignContent: Alignment.Top }) {
      Tabs({ barPosition: BarPosition.Start }) {
        ForEach(this.tabs, (title: string, index: number) => {
          TabContent() {
            this.TabContentView(index);
          }
          .tabBar(this.TabBarBuilder(title, index));
        }, (title: string) => title);
      }
      .barHeight(48) //页签栏固定高度，需与下方分割线的 margin 保持一致
      .barMode(BarMode.Scrollable) //页签按自身宽度排列，超出可横向滚动
      .onChange((index: number) => {
        this.currentIndex = index;
      })
      .width('100%')
      .height('100%');

      //页签栏正下方的通栏分割线
      Divider()
        .strokeWidth(0.5)
        .color($r('sys.color.ohos_id_color_component_normal'))
        .width('100%')
        .margin({ top: 48 });
    }
    .width('100%')
    .height('100%');
  }
}
