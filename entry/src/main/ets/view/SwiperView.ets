@Preview({ title: 'swiper', width: 1080, height: 1920 })
@Component
export struct SwiperView {
  @State swiperData: Resource[] = [];
  @State currentIndex: number = 0;

  aboutToAppear(): void {
    this.swiperData.push($r('app.media.banner_1'));
    this.swiperData.push($r('app.media.banner_2'));
    this.swiperData.push($r('app.media.banner_3'));
    this.swiperData.push($r('app.media.banner_4'));
  }

  build() {
    Column() {
      Swiper() {
        ForEach(this.swiperData, (item: Resource) => this.buildItem(item));
      }
      .autoPlay(true)
      .onChange((index: number) => {
        this.currentIndex = index;
      })
      .indicator(false); //无dot

      Row({ space: 10 }) {
        ForEach(this.swiperData, (item: Resource, index: number) => {
          Row()
            .width(this.currentIndex === index ? 16 : 6)
            .height(6)
            .borderRadius(3)
            .backgroundColor(this.currentIndex === index ? Color.Red : Color.Gray);
        });
      }.margin({ top: 15 });
    }
    .width('100%')
    .height('100%')
    .backgroundColor('#F5F5F5');
  }

  @Builder
  buildItem(item: Resource) {
    Image(item).width('100%');
  }
}