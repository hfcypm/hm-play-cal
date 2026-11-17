import { Article } from '../data/Article';
import { Banner } from '../data/Banner';
import { HomeItem } from '../data/home/HomeItem';
import { BannerItem } from '../data/home/BannerItem';
import { ArticleItem } from '../data/home/ArticleItem';
import { HomeViewModel } from '../viewmodel/HomeViewModel';
import { WebDetailParam } from './WebDetail';
import { ThemeManager, ThemePalette } from '../common/ThemeManager';

/**
 * 首页（博文 tab）：banner + 文章多类型单列表
 * HomePage：页面壳——持有 VM、生命周期触发，转发导航栈给 HomeView
 * HomeView：@ObjectLink 观察 VM 属性级变化（items/loadingMore/hasMore），Refresh + List 主体
 * 列表用 LazyForEach：VM 自身实现 IDataSource，按可视区懒创建/回收行组件，长列表省内存
 * BannerSwiper / ArticleItemView：列表项子组件，类型分发后各管各的渲染
 * 文章卡片点击 → pushPath WebDetail（携带链接 + 标题）
 */
@Component
export struct HomePage {
  @State vm: HomeViewModel = new HomeViewModel();
  //导航栈由 PlayHM 传入：列表点击 push 详情页
  navPathStack: NavPathStack = new NavPathStack();

  aboutToAppear(): void {
    this.vm.refresh();
  }

  build() {
    Column() {
      HomeView({ vm: this.vm, navPathStack: this.navPathStack });
    }
    .height('100%')
    .width('100%');
  }
}

@Component
struct HomeView {
  @ObjectLink vm: HomeViewModel;
  //导航栈：文章卡片点击 push WebDetail
  navPathStack: NavPathStack = new NavPathStack();
  //Refresh 转圈开关：$$ 双向绑给 Refresh，refresh 完成后置 false 收起
  @State isRefreshing: boolean = false;
  //banner 是否可见：驱动 Swiper.autoPlay，滑出停止轮播、回到顶部恢复
  @State bannerVisible: boolean = true;
  //主题订阅：页面渐变/卡片配色随深浅色切换
  @StorageProp('themeIsDark') isDark: boolean = false;

  build() {
    Column() {
      if (this.vm.items.length === 0 && this.vm.errorMsg !== '') {
        this.ErrorState();
      } else {
        Refresh({ refreshing: $$this.isRefreshing }) {
          if (this.vm.items.length === 0) {
            this.LoadingState();
          } else {
            List({ space: 8 }) {
              LazyForEach(this.vm, (item: HomeItem) => {
                ListItem() {
                  if (item instanceof BannerItem) {
                    BannerSwiper({ banners: item.banners, bannerVisible: this.bannerVisible });
                  } else if (item instanceof ArticleItem) {
                    //文章卡片点击 → Web 详情页：带链接 + 标题
                    ArticleItemView({ article: item.article })
                      .onClick(() => {
                        this.navPathStack.pushPath({
                          name: 'WebDetail',
                          param: new WebDetailParam(item.article.link, item.article.title)
                        });
                      });
                  }
                };
              }, (item: HomeItem) => item.key());

              //footer 槽位：固定 48 高，加载中/到底/空置三态在同一位置切换
              //关键：槽位高度恒定，loadingMore 翻转只是原位换内容，不产生列表插入位移——
              //否则新插入的 footer 会正好落进屏幕底部 72px（悬浮栏覆盖区），spinner 被压在栏后
              ListItem() {
                if (this.vm.loadingMore) {
                  Row({ space: 8 }) {
                    LoadingProgress().width(24).height(24);
                    Text($r('app.string.common_loading')).fontSize(12).fontColor(this.pal().textTertiary);
                  }
                  .width('100%')
                  .height(48)
                  .justifyContent(FlexAlign.Center);
                } else if (!this.vm.hasMore) {
                  Row() {
                    Text($r('app.string.list_no_more')).fontSize(12).fontColor(this.pal().textTertiary);
                  }
                  .width('100%')
                  .height(48)
                  .justifyContent(FlexAlign.Center);
                } else {
                  //空置态：同样占 48 高，保证三态高度一致
                  Row().width('100%').height(48);
                }
              };

              //底部收尾留白：悬浮底栏高 60 + 视觉间距 12，最后一个卡片可完整滚出底栏区域
              ListItem() {
                Row().height(72).width('100%');
              };
            }
            .scrollBar(BarState.Off)
            .width('100%')
            .height('100%')
            //可视区外上下各预加载 5 行，快滑不露白底；配合 LazyForEach 按需创建
            .cachedCount(5)
            //List 自身回弹关掉，下拉手势让位给 Refresh
            .edgeEffect(EdgeEffect.None)
            .onReachEnd(() => {
              this.vm.loadMore();
            })
            //banner 在 index 0：first > 0 即 banner 完全滑出
            .onScrollIndex((start: number) => {
              this.bannerVisible = start === 0;
            });
          }
        }
        .onRefreshing(() => {
          this.doRefresh();
        })
        .width('100%')
        .layoutWeight(1);
      }
    }
    .height('100%')
    .width('100%')
    //容器不再加固定 padding：列表全幅通顶通底，边距下沉为各 item 自身 margin（随内容滚动）
    .backgroundColor(this.pal().bgTop)
    .linearGradient({
      angle: 180,
      colors: [[this.pal().bgTop, 0.0], [this.pal().bgMid, 0.4], [this.pal().bgBottom, 1.0]]
    });
  }

  pal(): ThemePalette {
    return this.isDark ? ThemePalette.dark() : ThemePalette.light();
  }

  async doRefresh(): Promise<void> {
    await this.vm.refresh();
    this.isRefreshing = false;
  }

  @Builder
  LoadingState() {
    Column({ space: 12 }) {
      LoadingProgress().width(40).height(40);
      Text($r('app.string.common_loading')).fontSize(14).fontColor(this.pal().textTertiary);
    }
    .width('100%')
    .layoutWeight(1)
    .justifyContent(FlexAlign.Center);
  }

  @Builder
  ErrorState() {
    Column({ space: 16 }) {
      Text(this.vm.errorMsg)
        .fontSize(14)
        .fontColor(this.pal().textSecondary)
        .textAlign(TextAlign.Center);
      Button($r('app.string.common_retry')).onClick(() => {
        this.vm.refresh();
      });
    }
    .width('100%')
    .layoutWeight(1)
    .justifyContent(FlexAlign.Center);
  }
}

/**
 * banner 轮播子组件：高度定值 160（List 内子项不约束高度会塌陷）
 * autoPlay 由 bannerVisible 驱动：false 停止轮播，true 恢复
 */
@Component
struct BannerSwiper {
  banners: Banner[] = [];
  @Prop bannerVisible: boolean = true;

  build() {
    Swiper() {
      ForEach(this.banners, (banner: Banner) => {
        Stack({ alignContent: Alignment.Bottom }) {
          Image(banner.imageUrl)
            .width('100%')
            .height('100%')
            .objectFit(ImageFit.Cover)
            .borderRadius(8)
            .backgroundColor('#EEEEEE');
          //底部标题遮罩：透明→深色渐变（photo scrim），不依赖图片明暗，浅色图也托得住白字
          //弃用固定半透明玻璃条：磨砂在浅色图上整体偏亮，白字对比度不足
          Column() {
            Row() {
              Text(banner.title)
                .fontSize(14)
                .fontWeight(FontWeight.Medium)
                .fontColor(Color.White)
                .maxLines(1)
                .textOverflow({ overflow: TextOverflow.Ellipsis })
                .layoutWeight(1)
                //文字投影兜底：渐变+投影双保险，小字号在任何图上都清晰
                .textShadow({ radius: 4, color: 'rgba(0,0,0,0.5)', offsetY: 1 });
            }
            .width('100%')
            .padding({
              left: 12,
              right: 12,
              bottom: 10
            });
          }
          .width('100%')
          .height(56)
          .justifyContent(FlexAlign.End)
          .linearGradient({
            angle: 180,
            colors: [['rgba(0,0,0,0)', 0.0], ['rgba(17,24,39,0.45)', 0.55], ['rgba(17,24,39,0.78)', 1.0]]
          })
          .borderRadius({ bottomLeft: 8, bottomRight: 8 });
        }
        .width('100%')
        .height('100%');
      }, (banner: Banner) => banner.id.toString());
    }
    .autoPlay(this.bannerVisible)
    .interval(3000)
    .loop(true)
    .indicator(true)
    .width('100%')
    .height(160)
    //轮播永远在首位：顶部留白 + 左右边距都由自己持有，滚动时通到屏幕边缘
    .margin({ top: 12, left: 12, right: 12 });
  }
}

/** 文章行子组件：@ObjectLink 观察 Article，为后续行内状态变化（点赞/收藏）预留 */
@Component
struct ArticleItemView {
  @ObjectLink article: Article;
  //主题订阅：卡片配色/文字色随深浅色切换
  @StorageProp('themeIsDark') isDark: boolean = false;

  build() {
    Column({ space: 6 }) {
      Text(this.article.title)
        .fontSize(15)
        .fontWeight(FontWeight.Medium)
        .fontColor(this.pal().textPrimary)
        .maxLines(2)
        .textOverflow({ overflow: TextOverflow.Ellipsis })
        .width('100%');
      Text(this.article.chapter)
        .fontSize(12)
        .fontColor(this.pal().textSecondary)
        .maxLines(1)
        .textOverflow({ overflow: TextOverflow.Ellipsis })
        .width('100%');
      Row({ space: 12 }) {
        Text(this.article.author)
          .fontSize(11)
          .fontColor(this.pal().textTertiary)
          .layoutWeight(1)
          .maxLines(1)
          .textOverflow({ overflow: TextOverflow.Ellipsis });
        Text(this.article.time)
          .fontSize(11)
          .fontColor(this.pal().textTertiary);
      }
      .width('100%');
    }
    .alignItems(HorizontalAlign.Start)
    .padding(14)
    //奶白玻璃卡片：背后是静态渐变，磨砂模糊后视觉无差异，去掉 backgroundBlurStyle
    //省掉滚动时每张卡每帧的高斯采样（卡顿主因）；稍高不透明度补回质感
    .borderRadius(16)
    .backgroundColor(this.pal().cardBg)
    .border({ width: 0.5, color: this.pal().cardBorder })
    .shadow({ radius: 10, color: this.pal().cardShadow, offsetY: 4 })
    //卡片左右边距随内容滚动，列表区域保持全幅
    .margin({ left: 12, right: 12 });
  }

  pal(): ThemePalette {
    return this.isDark ? ThemePalette.dark() : ThemePalette.light();
  }
}
