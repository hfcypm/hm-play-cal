import { Banner } from '../data/Banner';
import { HomeItem } from '../data/home/HomeItem';
import { BannerItem } from '../data/home/BannerItem';
import { ArticleItem } from '../data/home/ArticleItem';
import { HomeViewModel } from '../viewmodel/HomeViewModel';
import { WebDetailParam } from './WebDetail';
import { Routes } from '../common/Routes';
import { ThemeManager, ThemePalette } from '../common/ThemeManager';
import { ListLoadingView, ListErrorView, ListLoadFooter, ListBottomSpacer }
  from '../components/ListStateViews';
import { ArticleCard } from '../components/ArticleCard';
import { tabBarCollapse, TabBarCollapse } from '../common/TabBarCollapse';

import { KEY_PALETTE_EPOCH, KEY_THEME_IS_DARK } from '../common/AppStorageKeys';
/**
 * 首页（博文 tab）：banner + 文章多类型单列表
 * HomePage：页面壳——持有 VM、生命周期触发，转发导航栈给 HomeView
 * HomeView：@ObjectLink 观察 VM 属性级变化（items/loadingMore/hasMore），Refresh + List 主体
 * 列表用 LazyForEach：VM 自身实现 IDataSource，按可视区懒创建/回收行组件，长列表省内存
 * 加载/错误态与 footer 槽位用 ListStateViews 公共组件（四列表页共用）；
 * 文章卡片用 ArticleCard 公共组件（与体系详情共用），点击 → pushPath WebDetail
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
  //主题订阅：页面渐变配色随深浅色切换
  @StorageProp(KEY_THEME_IS_DARK) isDark: boolean = false;
  //主题/皮肤发布计数：ThemeManager 每次切换递增；pal() 读取作渲染依赖锚点，
  //保证切皮肤（深浅不变）时本组件也即时重着色
  @StorageProp(KEY_PALETTE_EPOCH) paletteEpoch: number = 0;

  build() {
    Column() {
      if (this.vm.items.length === 0 && this.vm.errorMsg !== '') {
        ListErrorView({
          errorMsg: this.vm.errorMsg,
          onRetry: () => {
            this.vm.refresh();
          }
        });
      } else {
        Refresh({ refreshing: $$this.isRefreshing }) {
          if (this.vm.items.length === 0) {
            ListLoadingView();
          } else {
            List({ space: 8 }) {
              LazyForEach(this.vm, (item: HomeItem) => {
                ListItem() {
                  if (item instanceof BannerItem) {
                    BannerSwiper({ banners: item.banners, bannerVisible: this.bannerVisible });
                  } else if (item instanceof ArticleItem) {
                    //文章卡片点击 → Web 详情页：带链接 + 标题
                    ArticleCard({ article: item.article })
                      .onClick(() => {
                        this.navPathStack.pushPath({
                          name: Routes.WEB_DETAIL,
                          param: new WebDetailParam(item.article.link, item.article.title)
                        });
                      });
                  }
                };
              }, (item: HomeItem) => item.key());

              //footer 三态槽位（加载中/到底/空置）+ 底部留白：公共组件，槽位高度恒定不产生插入位移
              ListItem() {
                ListLoadFooter({ loadingMore: this.vm.loadingMore, hasMore: this.vm.hasMore });
              };

              ListItem() {
                ListBottomSpacer();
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
            //banner 在 index 0：first > 0 即 banner 完全滑出；同时驱动底栏收缩/展开
            .onScrollIndex((start: number) => {
              this.bannerVisible = start === 0;
              tabBarCollapse.report(start === 0 ? 0 : TabBarCollapse.COLLAPSE_OFFSET + 1);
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
    //读取发布计数建立渲染依赖：主题/皮肤切换发布后（epoch+1）本组件重新取色
    const revision: number = this.paletteEpoch;
    return revision >= 0 && this.isDark ? ThemePalette.dark() : ThemePalette.light();
  }

  async doRefresh(): Promise<void> {
    await this.vm.refresh();
    this.isRefreshing = false;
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
            //加载期占位图：弱网不闪白底，观感与失败态统一
            .alt($r('app.media.img_placeholder'))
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
