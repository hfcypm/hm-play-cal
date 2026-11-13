// 系统路由表入口：buildMethod 对应的导出 @Builder
@Builder
export function NavSearchPageBuilder() {
  NavSearchPage();
}

@Component
export struct NavSearchPage {
  navPathStack: NavPathStack = new NavPathStack();

  build() {
    NavDestination() {
      Column({ space: 12 }) {
        Button('选 NVDA').onClick(() => {
          this.navPathStack.pop('NVDA');
        });
        Button('选 MSFT').onClick(() => {
          this.navPathStack.pop('MSFT');
        });
        Button('取消').onClick(() => {
          this.navPathStack.pop('');
        });
      }.padding(16);
    }
    .title('搜索')
    .onReady((ctx: NavDestinationContext) => {
      this.navPathStack = ctx.pathStack;
    });
  }
}