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
      Text(this.equation).height(30);
      TextInput({ text: $$this.num1, placeholder: '请输入第一个数' })
        .type(InputType.Number)
        .borderRadius(5)
        .borderWidth(0.5);

      TextInput({ text: $$this.num2, placeholder: '请输第二个数' })
        .type(InputType.Number)
        .borderRadius(5)
        .borderWidth(0.5);

      Row({ space: 15 }) {
        Button('+')
          .layoutWeight(1)
          .borderRadius(5)
          .onClick(() => {
            this.sign = '+';
            this.result = (Number(this.num1) + Number(this.num2)).toString();
            this.showFormatResult();
            this.hideKeyBoard();
          });
        Button('-')
          .layoutWeight(1)
          .borderRadius(5)
          .onClick(() => {
            this.sign = '-';
            this.result = (Number(this.num1) - Number(this.num2)).toString();
            this.showFormatResult();
            this.hideKeyBoard();
          });
        Button('x')
          .layoutWeight(1)
          .borderRadius(5)
          .onClick(() => {
            this.sign = 'x';
            this.result = (Number(this.num1) * Number(this.num2)).toString();
            this.showFormatResult();
            this.hideKeyBoard();
          });
        Button('/')
          .layoutWeight(1)
          .borderRadius(5)
          .onClick(() => {
            this.sign = '/';
            this.result = (Number(this.num1) / Number(this.num2)).toString();
            this.showFormatResult();
            this.hideKeyBoard();
          });
      }.height(56);

      Button('清空').onClick(() => {
        this.num1 = '';
        this.num2 = '';
        this.sign = '';
        this.result = '';
        this.equation = '';
        this.hideKeyBoard();
      }).borderRadius(5);

    }.width('100%').height(200).padding(20);
  }

  showFormatResult() {
    this.equation = `${this.num1} ${this.sign} ${this.num2} = ${this.result}`;
  }

  hideKeyBoard() {
    this.getUIContext().getFocusController().clearFocus();
  }
}