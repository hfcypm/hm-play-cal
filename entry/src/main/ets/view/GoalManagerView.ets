//目标管理view

@Component
export struct GoalManagerView {
  @State goals: Goal[] = [{ title: '学习ArkUI', progress: 50 }, { title: '完成6个案例', progress: 30 }];
  @State inputTitle: string = '';

  build() {
    Column({ space: 10 }) {
      Text('目标管理').fontSize(28);
      Row({ space: 10 }) {
        TextInput({ placeholder: '新项目名称' })
          .layoutWeight(1)
          .borderRadius(5)
          .onChange((value) => {
            this.inputTitle = value;
          })
        ;
        Button('添加')
          .type(ButtonType.Normal).borderRadius(3)
          .onClick(() => {
            if (this.inputTitle !== '') {
              this.goals.push({ title: this.inputTitle, progress: 0 });
              this.goals = [...this.goals];
              this.inputTitle = '';
            }
          })
        ;
      };

      //列表数据
      List({ space: 12 }) {
        ForEach(this.goals, (goal: Goal, index: number) => {
          ListItem() {
            Column() {
              //1.标题
              Text(goal.title);
              //2.进度
              Progress({ value: goal.progress, total: 100, type: ProgressType.Linear }).width('100%');
              //3.row 容器
              Row({ space: 10 }) {
                Button('+10%').type(ButtonType.Normal).borderRadius(3).onClick(() => {
                  this.goals[index].progress = Math.min(100, this.goals[index].progress + 10);
                  this.goals = [...this.goals];
                });
                Text(goal.progress + '%');
              }
              .padding(12)
              .borderRadius(8)
              .background('#f5f5f5');
            };
          };
        });
      }
      .padding(10)
      .width('100%');

    }.width('100%');
  }
}

interface Goal {
  title: string;
  progress: number;
}