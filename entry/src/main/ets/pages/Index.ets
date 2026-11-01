//容器页面：按钮切换两个子页面
import { CalculatorView } from '../view/CalculatorView';
import { PixelConvertView } from '../view/PixelConvertView';
import { ProvinceCityView } from '../view/ProvinceCityView';
import { LuckyDraw } from '../view/LuckyDraw';
import {TodoListView} from '../view/TodoListView'

@Entry
@Component
struct Index {
  //当前展示的页面下标：0 计算器，1 像素转换
  @State currentPage: number = 0;

  //切换按钮：选中态高亮
  @Builder
  TabButton(title: string, index: number) {
    Button(title)
      .layoutWeight(1)
      .backgroundColor(this.currentPage === index
        ? $r('sys.color.ohos_id_color_activated')
        : $r('sys.color.ohos_id_color_button_normal'))
      .fontColor(this.currentPage === index
        ? Color.White
        : $r('sys.color.ohos_id_color_text_primary'))
      .onClick(() => {
        this.currentPage = index;
      });
  }

  build() {
    Column({ space: 20 }) {
      Row({ space: 12 }) {
        this.TabButton('计算器', 0);
        this.TabButton('像素转换', 1);
        this.TabButton('省市联动', 2);
        this.TabButton('幸运抽奖', 3);
        this.TabButton('待做列表', 4);
      }.width('100%');

      //条件渲染：同一时刻只挂载一个页面
      if (this.currentPage === 0) {
        CalculatorView();
      } else if (this.currentPage === 1) {
        PixelConvertView();
      } else if (this.currentPage === 2) {
        ProvinceCityView();
      } else if (this.currentPage === 3) {
        LuckyDraw();
      } else {
        TodoListView();
      }
    }
    .width('100%')
    .height('100%')
    .padding(20);
  }
}