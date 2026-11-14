import { setStatusBar } from '../../common/StatusBarUtil';

// 系统路由表入口：buildMethod 对应的导出 @Builder
@Builder
export function NavSearchPageBuilder() {
  NavSearchPage();
}

@Component
export struct NavSearchPage {
  navPathStack: NavPathStack = new NavPathStack();

  //自定义标题：必须抽成 @Builder，title 传 this.xxx
  //（@Builder 内可直接访问 this.xxx，且随状态刷新）
  @Builder
  NavigationTitle() {
    Row() {
      Text('搜索').fontSize(30).fontColor(Color.Black).layoutWeight(1).fontWeight(FontWeight.Medium);
      Text('共 3 条结果').fontSize(12).fontColor(Color.Gray);
    }
    .width('100%');
  }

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
    .title(this.NavigationTitle)
    .hideBackButton(true)
    .onReady((ctx: NavDestinationContext) => {
      this.navPathStack = ctx.pathStack;
    })
    //本页展示时：状态栏换成蓝底白字（自定义示例）
    .onShown(() => {
      setStatusBar(this.getUIContext(), '#2577F8', '#FFFFFF');
    })
    //离开本页时：恢复主页的白底黑字
    .onHidden(() => {
      setStatusBar(this.getUIContext(), '#FFFFFF', '#000000');
    });
  }
}