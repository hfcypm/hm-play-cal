import hilog from "@ohos.hilog";

@Component
export struct NavPathStackContainerPage {
  private patchStack: NavPathStack = new NavPathStack();
  @State list: string[] = ['apple', 'tsla'];
  @State isLoggedIn: boolean = false;

  @Builder
  NavigationTitle() {
    Row() {
      Text('自选股').fontSize(30);
    }
    .backgroundColor(Color.Gray)
    .width('100%')
    .height(50)
    .justifyContent(FlexAlign.Center);
  }

  aboutToAppear(): void {
    hilog.info(123, 'wendell', '%s');
    //练习3：路由拦截器，未登录时禁止进入详情页
    this.patchStack.setInterception({
      willShow: (from: NavDestinationContext | NavBar, to: NavDestinationContext | NavBar,
        operation: NavigationOperation, isAnimated: boolean): void => {
        if (operation === NavigationOperation.PUSH && to !== 'navBar'
          && to.pathInfo.name === 'Detail' && !this.isLoggedIn) {
          this.getUIContext().getPromptAction().showToast({ message: '请先登录' });
          this.patchStack.pop();
        }
      }
    });
  }

  build() {
    //PageMap 已删除：Detail/Search/Login/Flow* 全部由 router_map.json 系统路由表解析
    Navigation(this.patchStack) {
      Column({ space: 12 }) {
        //练习3：登录状态展示与登录/退出
        Text(this.isLoggedIn ? '已登录' : '未登录');
        Button(this.isLoggedIn ? '退出登录' : '去登录').onClick(() => {
          if (this.isLoggedIn) {
            this.isLoggedIn = false;
          } else {
            this.patchStack.pushPathByName('Login', '', (popInfo: PopInfo) => {
              const result: string = (popInfo.result as string) ?? '';
              if (result === 'ok') {
                this.isLoggedIn = true;
                this.getUIContext().getPromptAction().showToast({ message: '登录成功' });
              }
            });
          }
        });

        //添加股票
        Button('添加股票').onClick(() => {
          this.patchStack.pushPathByName('Search', '', (popInfo: PopInfo) => {
            //练习2：onPop 只在带 result 的 pop 时触发
            //（系统返回键/无参 pop 不触发回调，自然不会误加数据）
            const picked: string = (popInfo.result as string) ?? '';
            if (picked.length === 0) {
              this.getUIContext().getPromptAction().showToast({ message: '已取消' });
              return;
            }
            this.getUIContext().getPromptAction().showToast({ message: picked });
            if (this.list.indexOf(picked) < 0) {
              this.list.push(picked);
            }
          });
        });

        //练习4：三级流程入口
        Button('三级流程演示').onClick(() => {
          this.patchStack.pushPathByName('FlowHome', 1, (pop: PopInfo) => {
            const result = pop.result as string ?? "";
            console.log('result:' + result);
          });
        });

        //列表
        List() {
          ForEach(this.list, (s: string) => {
            ListItem() {
              Text(s)
                .width('100%')
                .padding(16)
                .backgroundColor('#EEEEEE')
                .onClick(() => {
                  this.patchStack.pushPathByName('Detail', s);
                });
            };
          }, (s: string) => s);
        };
      }
      .alignItems(HorizontalAlign.Center)
      .width('100%')
      .height('100%');
    }
    .title(this.NavigationTitle())
    .mode(NavigationMode.Stack);
  }
}
