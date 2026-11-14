@Component
export struct System {
  build() {
    Column() {
      Text('体系').fontSize(30).fontColor(Color.Black);
    }
    .alignItems(HorizontalAlign.Center)
    .justifyContent(FlexAlign.Center)
    .backgroundColor(Color.Yellow)
    .layoutWeight(1)
    .width('100%')
    .height('100%');
  }
}