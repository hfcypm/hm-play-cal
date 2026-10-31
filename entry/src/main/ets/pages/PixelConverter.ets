//像素转换-px 转 vp 工具
@Entry
@Component
struct PixelConvert {
  @State pixValue: string = '';
  @State vpValue: string = '';

  build() {
    Column({ space: 10 }) {
      Text('px 转 vp 工具').fontSize(20).fontWeight(500);

      Divider().height(1).background("#ccc");

      TextInput({ placeholder: '请输入px 值' })
        .borderRadius(5)
        .type(InputType.Number)
        .onChange((value) => {
          this.pixValue = value;
          const px = Number(value);
          this.vpValue = isNaN(px) ? '' : (px / 3).toFixed(2);
        })
        .width('100%');

      Text(`${this.pixValue || 0} px = ${this.vpValue || 0} vp`);

    }.padding({ left: 15, right: 15 }).width('100%');

  }
}