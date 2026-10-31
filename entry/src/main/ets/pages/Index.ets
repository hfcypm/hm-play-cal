//只练：状态管理、按钮点击、两数运算
import { Font } from '@ohos.arkui.UIContext';

@Entry
@Component
struct Calculator {
  @State num1: string = '';
  @State num2: string = '';
  @State result: string = '';
  //公式符号
  @State sign: string = '';
  //公式
  @State equation: string = '';

  build() {
    Column({ space: 20 }) {
      Text('简易计算器').fontSize(24);
      //返回结果
      Text(this.equation);
      TextInput({ placeholder: '请输入第一个数' })
        .type(InputType.Number)
        .borderRadius(5)
        .borderWidth(0.5)
        .onChange((value) => {
          this.num1 = value;
        });

      TextInput({ placeholder: '请输第二个数' })
        .type(InputType.Number)
        .borderRadius(5)
        .borderWidth(0.5)
        .onChange((value) => {
          this.num2 = value;
        });

      Row({ space: 15 }) {
        Button('+')
          .layoutWeight(1)
          .borderRadius(5)
          .onClick(() => {
            this.sign = '+';
            this.result = (Number(this.num1) + Number(this.num2)).toString();
            this.showFormatResult();
          });
        Button('-')
          .layoutWeight(1)
          .borderRadius(5)
          .onClick(() => {
            this.sign = '-';
            this.result = (Number(this.num1) - Number(this.num2)).toString();
            this.showFormatResult();
          });
        Button('x')
          .layoutWeight(1)
          .borderRadius(5)
          .onClick(() => {
            this.sign = 'x';
            this.result = (Number(this.num1) * Number(this.num2)).toString();
            this.showFormatResult();
          });
        Button('/')
          .layoutWeight(1)
          .borderRadius(5)
          .onClick(() => {
            this.sign = '/';
            this.result = (Number(this.num1) / Number(this.num2)).toString();
            this.showFormatResult();
          });
      }.height(56);

      Button('清空').onClick(() => {
        this.equation = '';
      }).borderRadius(5);

    }.width('100%').height(200).padding(20);
  }

  showFormatResult() {
    this.equation = $r(this.num1) + ' ' + this.sign + ' ' + $r(this.num2) + ' =' + $r(this.result);
  }
}