// 系统路由表入口：buildMethod 对应的导出 @Builder
@Builder
export function NavDetailPageBuilder() {
  NavDetailPage();
}

@Component
export struct NavDetailPage {
  //导航堆栈
  navPathStack: NavPathStack = new NavPathStack();
  @State symbol: string = '';
  @State full: boolean = false;

  build() {
    NavDestination() {
      Column({ space: 12 }) {
        Text(this.symbol).fontSize(28);
        Text(this.full ? '全屏模式' : '普通模式');
        Button('切换全屏').onClick(() => {
          this.full = !this.full;
        });
      }
      .padding(16);
    }
    .title(this.symbol)
    .hideTitleBar(this.full)
    .onReady((ctx: NavDestinationContext) => {
      //读取参数
      this.navPathStack = ctx.pathStack;
      this.symbol = ctx.pathInfo.param as string;
    })
    .onBackPressed(() => {
      if (this.full) {
        this.full = false;
        return true;
      }
      return false;
    });
  }
}