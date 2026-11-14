@Component
export struct Official {
  build() {
    Column() {
      Text('公众号').fontSize(30).fontColor(Color.Black);
    }
    .alignItems(HorizontalAlign.Center)
    .justifyContent(FlexAlign.Center)
    .backgroundColor(Color.Blue)
    .layoutWeight(1)
    .width('100%')
    .height('100%');
  }
}