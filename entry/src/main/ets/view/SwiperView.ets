@Preview({ title: 'swiper', width: 1080, height: 1920 })
@Component
export struct SwiperView {
  @State swiperData: Resource[] = [];
  @State currentIndex: number = 0;
  private swiperController: SwiperController = new SwiperController();

  aboutToAppear(): void {
    this.swiperData.push($r('app.media.banner_1'));
    this.swiperData.push($r('app.media.banner_2'));
    this.swiperData.push($r('app.media.banner_3'));
    this.swiperData.push($r('app.media.banner_4'));
  }

  build() {
    Column() {
      Stack() {
        Swiper(this.swiperController) {
          ForEach(this.swiperData, (item: Resource, index: number) => this.buildItem(item, index));
        }
        .autoPlay(true)
        .loop(true)
        .onChange((index: number) => {
          this.currentIndex = index;
          console.log('当前索引：：' + this.currentIndex);
        })
        .loop(false)
        .indicator(false); //无dot
        Row() {
          Image($r('app.media.arrow_left'))
            .width(30)
            .height(30)
            .margin({ left: 10 })
            .onClick(() => this.swiperController.showPrevious());
          Blank().layoutWeight(1);
          Image($r('app.media.arrow_right'))
            .width(30)
            .height(30)
            .margin({ right: 10 })
            .onClick(() => this.swiperController.showNext());
        };
      };

      //指示器
      Row({ space: 10 }) {
        ForEach(this.swiperData, (item: Resource, index: number) => {
          Row()
            .width(this.currentIndex === index ? 16 : 6)
            .height(6)
            .borderRadius(3)
            .backgroundColor(this.currentIndex === index ? Color.Red : Color.Gray);
        });
      }.margin({ top: 15 });

      //标签位置页码
      Row() {
        Blank().layoutWeight(1);
        Text((this.currentIndex + 1) + '/' + this.swiperData.length)
          .fontColor(Color.Gray)
          .margin({ right: 10 });
      };
    }
    .width('100%')
    .height('100%')
    .backgroundColor('#F5F5F5');
  }

  @Builder
  buildItem(item: Resource, index: number) {
    Image(item).width('100%').onClick(() => this.showMsg(index));
  }

  showMsg(index: number): void {
    this.getUIContext().getPromptAction().showToast({ message: '当前页：' + (index + 1) });
  }
}