import { NavDetailPage } from "./NavDetailPage";
import { NavSearchPage } from "./NavSearchPage";

@Component
export struct NavPathStackContainerPage {
  private patchStack: NavPathStack = new NavPathStack();
  @State list: string[] = ['apple', 'tsla'];

  @Builder
  PageMap(name: string, param: Object) {
    if (name === 'Detail') {
      NavDetailPage();
    } else if (name === 'Search') {
      NavSearchPage();
    }
  }

  build() {
    Navigation(this.patchStack) {
      Column({ space: 12 }) {
        //添加股
        Button('添加股票').onClick(() => {
          // 跳转进入搜索页面
          this.patchStack.pushPathByName('Search', '', (popInfo: PopInfo) => {
            //下一个页面的回调函数 如果数据源中没有此参数 刚加入该列表进行渲染
            const picked = popInfo.result as string;
            this.getUIContext().getPromptAction().showToast({ message: picked });
            if (picked && this.list.indexOf(picked) < 0) {
              this.list.push(picked);
            }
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
      .padding(16);
    }
    .title('自选股')
    .mode(NavigationMode.Stack)
    .navDestination(this.PageMap);
  }
}