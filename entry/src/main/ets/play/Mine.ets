@Component
export struct Mine {
  build() {
    Column() {
      Text('我').fontSize(30).fontColor(Color.Black);
    }
    .alignItems(HorizontalAlign.Center)
    .justifyContent(FlexAlign.Center)
    .backgroundColor(Color.Orange)
    .layoutWeight(1)
    .width('100%')
    .height('100%');
  }
}