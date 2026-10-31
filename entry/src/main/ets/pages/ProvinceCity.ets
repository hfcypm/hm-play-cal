@Component
export struct ProvinceCityView {
  @State selectedProvince: string = '';
  @State cities: string[] = [];
  @State selectedCity: string = '';
  private data: Province[] = [
    { name: '广东', cities: ['广州', '深圳', '珠海'] },
    { name: '浙江', cities: ['杭州', '宁波', '温州'] },
    { name: '四川', cities: ['成都', '绵阳', '德阳'] },
  ];

  //默认选中第一组数据
  aboutToAppear(): void {
    this.selectedProvince = this.data[0].name;
    this.cities = this.data[0].cities;
    this.selectedCity = this.data[0].cities[0];
  }

  build() {
    Row() {
      //左侧
      List() {
        ForEach(this.data, (item: Province) => {
          ListItem() {
            Text(item.name)
              .padding(10)
              .fontSize(18)
              .fontColor(this.selectedProvince === item.name ? Color.Blue : Color.Black)
              .onClick(() => {
                this.selectedProvince = item.name;
                this.cities = item.cities;
                this.selectedCity = item.cities[0];
              });
          };
        });
      }.width('40%');

      Divider()
        .background(Color.Gray)
        .width(1)
        .height('100%');

      //右侧
      List() {
        ForEach(this.cities, (item: string) => {
          ListItem() {
            Text(item)
              .fontSize(18)
              .padding(12)
              .fontColor(this.selectedCity === item ? Color.Orange : Color.Black)
              .onClick(() => {
                this.selectedCity = item;
              });
          };
        });
      }.width('60%');
    };
  }
}

interface Province {
  name: string;
  cities: string[];
}