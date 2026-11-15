import { Banner } from '../data/Banner';
import { BannerViewModel } from '../viewmodel/BannerViewModel';

/**
 * 「博文」页（wanandroid banner 轮播）：V1 架构分层示范
 * Article：页面壳——只持有 VM、生命周期触发、组装子组件
 * BannerView：渲染子组件——@ObjectLink 观察 VM 属性级变化，纯渲染 + 事件转发
 * 数据流：aboutToAppear → vm.load() → bannerRepo（DTO→Banner 转换）→ 应答赋值 → @ObjectLink 刷新
 */
@Component
export struct Article {
  @State vm: BannerViewModel = new BannerViewModel();

  aboutToAppear(): void {
    this.vm.load();
  }

  build() {
    Column() {
      BannerView({ vm: this.vm }).height(150);
    }
    .height('100%')
    .width('100%')
    .padding(16);
  }
}

/**
 * 渲染子组件必须独立 struct：页面壳的 @State 只能观察 VM 引用整体替换，
 * loading/banners 的属性级变化只有 @ObjectLink 才观察得到（V1 观察边界）
 */
@Component
struct BannerView {
  @ObjectLink vm: BannerViewModel;

  build() {
    if (this.vm.loading) {
      Column({ space: 12 }) {
        LoadingProgress().width(40).height(40);
        Text('加载中…').fontSize(14).fontColor(Color.Gray);
      }
      .width('100%')
      .layoutWeight(1)
      .justifyContent(FlexAlign.Center);
    } else if (this.vm.errorMsg !== '') {
      Column({ space: 16 }) {
        Text(this.vm.errorMsg)
          .fontSize(14)
          .fontColor(Color.Gray)
          .textAlign(TextAlign.Center);
        Button('重试').onClick(() => {
          this.vm.load();
        });
      }
      .width('100%')
      .layoutWeight(1)
      .justifyContent(FlexAlign.Center);
    } else {
      Column() {
        Swiper() {
          ForEach(this.vm.banners, (banner: Banner) => {
            Stack({ alignContent: Alignment.BottomStart }) {
              Image(banner.imageUrl)
                .width('100%')
                .height('100%')
                .objectFit(ImageFit.Cover)
                .borderRadius(8)
                .backgroundColor('#EEEEEE');
              Text(banner.title)
                .fontSize(14)
                .fontColor(Color.White)
                .maxLines(1)
                .textOverflow({ overflow: TextOverflow.Ellipsis })
                .margin(10);
            }
            .width('100%')
            .height('100%');
          }, (banner: Banner) => banner.id.toString());
        }
        .autoPlay(true)
        .interval(3000)
        .loop(true)
        .indicator(true)
        .width('100%')
        .layoutWeight(1);
      }.backgroundColor('#F7F8FA');
    }
  }
}
