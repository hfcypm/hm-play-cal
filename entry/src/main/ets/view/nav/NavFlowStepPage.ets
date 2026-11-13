// 系统路由表入口：三级流程复用同一个页面，通过 name + param 区分步骤
@Builder
export function NavFlowStepPageBuilder() {
  NavFlowStepPage();
}

@Component
export struct NavFlowStepPage {
  navPathStack: NavPathStack = new NavPathStack();
  @State step: number = 1;
  //popToName 回传结果的落点：闭包 this 是流程首页实例
  @State backResult: string = '';

  //标题
  @Builder
  NavigationTitle() {
    Row() {
      Text(`流程步骤${this.step}`)
        .fontSize(30)
        .fontWeight(FontWeight.Medium);
    }
    .width('100%')
    .height(50)
    .justifyContent(FlexAlign.Center)
    .alignItems(VerticalAlign.Center);
  }

  build() {
    NavDestination() {
      Column({ space: 12 }) {
        Text(`当前步骤：${this.step}`).fontSize(24);
        if (this.step === 1) {
          if (this.backResult.length > 0) {
            Text(`收到返回：${this.backResult}`).fontColor(Color.Red);
          }
          Button('下一步：步骤2').onClick(() => {
            this.navPathStack.pushPathByName('FlowStep2', 2, (pop: PopInfo) => {
              //从上个页面返回参数
              const param1 = pop.info.name;
              const result1 = pop.result as string;
              console.log(result1);
              //popToName('FlowHome', result) 时 FlowStep2 出栈，这里触发
              this.backResult = result1 ?? '';
            });
          });
          Button('返回上一个页面').onClick(() => {
            this.navPathStack.pop(this.step);
          });
        } else if (this.step === 2) {
          Button('下一步：步骤3').onClick(() => {
            this.navPathStack.pushPathByName('FlowStep3', 3, (pop: PopInfo) => {
              const param2 = pop.info.name;
              const result2 = pop.result as string;
              console.log(result2);
            });
          });
          Button('返回上一个页面').onClick(() => {
            this.navPathStack.pop(this.step);
          });
        } else {
          //练习4：popToName 一次性退回栈内指定名字的页面（跨两级）
          Button('一键回流程首页（popToName）').onClick(() => {
            this.navPathStack.popToName('FlowHome', '回归原处...');
          });
          Button('逐级返回（pop）').onClick(() => {
            this.navPathStack.pop(this.step + '：页面');
          });
        }
      }
      .padding(16);
    }
    .title(this.NavigationTitle)
    .hideBackButton(true)
    .onShown(() => {
      console.log('onShown:step>>', this.step);
    })
    .onReady((ctx: NavDestinationContext) => {
      this.navPathStack = ctx.pathStack;
      this.step = (ctx.pathInfo.param as number) ?? 1;
    });
  }
}
