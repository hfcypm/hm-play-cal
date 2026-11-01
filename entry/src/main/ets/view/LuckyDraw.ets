//幸运抽奖
@Component
export struct LuckyDraw {
  @State rotation: number = 0;
  @State result: string = '';
  private prizes: string[] = ['一等奖', '二等奖', '三等奖', '谢谢参与'];

  build() {
    Column({ space: 20 }) {
      Text('简易抽奖').fontSize(20);
      // 用一个色块代表转盘
      Text('🎡').fontSize(100).rotate({ angle: this.rotation });
      //开始抽奖
      Button('开始抽奖').onClick(() => this.spin());

      if (this.result !== '') {
        Text('恭喜获得：' + this.result).fontSize(20).fontColor(Color.Red);
      }
    }.padding(15)
    .width('100%');
  }

  spin() {

    const randomIndex = Math.floor(Math.random() * this.prizes.length);
    const spinAngle = 360 * 5 + randomIndex * 90;
    this.getUIContext().animateTo({ duration: 2000, curve: Curve.EaseOut }, () => {
      this.rotation = spinAngle;
    });
    setTimeout(() => {
      this.result = this.prizes[randomIndex];
      this.rotation = 0;
    }, 2000);
  }
}