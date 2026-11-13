// 系统路由表入口：Login 名对应的导出 @Builder
@Builder
export function NavLoginPageBuilder() {
  NavLoginPage();
}

@Component
export struct NavLoginPage {
  navPathStack: NavPathStack = new NavPathStack();

  build() {
    NavDestination() {
      Column({ space: 12 }) {
        Text('模拟登录页').fontSize(24);
        Button('登录成功').onClick(() => {
          this.navPathStack.pop('ok');
        });
        Button('取消').onClick(() => {
          this.navPathStack.pop('');
        });
      }
      .padding(16);
    }
    .title('登录')
    .onReady((ctx: NavDestinationContext) => {
      this.navPathStack = ctx.pathStack;
    });
  }
}
