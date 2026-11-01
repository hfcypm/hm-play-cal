//简化待做列表
@Component
export struct TodoListView {
  @State todos: string[] = ['学习ArkTS', '完成案例练习'];
  @State inputText: string = '';

  build() {
    Column() {
      Text('待办清单').fontSize(24);
      Row({ space: 10 }) {
        TextInput({ text: $$this.inputText, placeholder: '请输入待办事项' })
          .borderRadius(5)
          .layoutWeight(1);

        Button('添加').type(ButtonType.Normal).borderRadius(5).onClick(() => {
          if (this.inputText.trim() !== '') {
            //一步生成新数组赋值，比 push + 拷贝更清晰
            this.todos = [...this.todos, this.inputText];
            this.inputText = '';
            this.getUIContext().getFocusController().clearFocus();
          }
        });
      };

      //列表区域
      List() {
        ForEach(this.todos, (item: string, index: number) => {
          ListItem() {
            Column() {
              Row({ space: 10 }) {
                Text(item).layoutWeight(1);
                Button('删除').type(ButtonType.Normal)
                  .borderRadius(5).backgroundColor(Color.Red).onClick(() => {
                  //一步生成新数组，去掉下标为 index 的项
                  this.todos = this.todos.filter((_, i: number) => i !== index);
                });
              }.padding({ top: 10, bottom: 10 }).borderRadius(8);

              //分割线只出现在条目之间，最后一条后面不加
              if (index < this.todos.length - 1) {
                Divider().strokeWidth(1).color('#E5E5E5');
              }
            };
          };
        });
      }.scrollBar(BarState.Off);
    }
    .width('100%');
  }
}