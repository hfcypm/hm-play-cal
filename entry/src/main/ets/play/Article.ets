@Component
export struct Article {
  build() {
    Column() {
      Text('首页').fontSize(30).fontColor(Color.Black);
    }
    .alignItems(HorizontalAlign.Center)
    .justifyContent(FlexAlign.Center)
    .backgroundColor(Color.Brown)
    .layoutWeight(1)
    .width('100%')
    .height('100%');
  }
}