//像素单位转换页面：px 与 vp 互转
import { display } from '@kit.ArkUI';

@Component
export struct PixelConvertView {
  @State inputValue: string = '';
  //0: px → vp，1: vp → px（不能用 direction 命名，与 ArkUI 内置通用属性冲突）
  @State convertType: number = 0;
  @State output: string = '请输入数值后点击转换';

  build() {
    Column({ space: 16 }) {
      Text('像素单位转换').fontSize(24);

      TextInput({ text: $$this.inputValue, placeholder: '请输入数值' })
        .type(InputType.Number)
        .borderRadius(5)
        .borderWidth(0.5);

      Row({ space: 15 }) {
        Button('px → vp')
          .layoutWeight(1)
          .borderRadius(5)
          .backgroundColor(this.convertType === 0
            ? $r('sys.color.ohos_id_color_activated')
            : $r('sys.color.ohos_id_color_button_normal'))
          .onClick(() => {
            this.convertType = 0;
            this.convert();
          });
        Button('vp → px')
          .layoutWeight(1)
          .borderRadius(5)
          .backgroundColor(this.convertType === 1
            ? $r('sys.color.ohos_id_color_activated')
            : $r('sys.color.ohos_id_color_button_normal'))
          .onClick(() => {
            this.convertType = 1;
            this.convert();
          });
      }.height(48).width('100%');

      Text(`结果：${this.output}`).fontSize(18);

    }.width('100%');
  }

  convert() {
    const value = Number(this.inputValue);
    if (this.inputValue === '' || Number.isNaN(value)) {
      this.output = '请先输入有效数值';
      return;
    }
    //屏幕像素密度：1vp = densityPixels px；API 可能抛异常，按 ArkTS 规范捕获
    let density = 1;
    try {
      density = display.getDefaultDisplaySync().densityPixels;
    } catch (err) {
      this.output = '获取屏幕信息失败';
      return;
    }
    this.output = this.convertType === 0
      ? `${value}px = ${(value / density).toFixed(2)}vp`
      : `${value}vp = ${(value * density).toFixed(2)}px`;
  }
}
