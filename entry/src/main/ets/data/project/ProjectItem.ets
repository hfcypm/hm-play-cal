/**
 * 项目卡片 UI 模型：@Observed 配合列表项子组件 @ObjectLink
 * author 已做兜底（author 空取 shareUser，都空取"匿名作者"）
 */
@Observed
export class ProjectItem {
  id: number;
  title: string;
  desc: string;
  cover: string;
  author: string;
  time: string;
  link: string;

  constructor(id: number, title: string, desc: string, cover: string,
    author: string, time: string, link: string) {
    this.id = id;
    this.title = title;
    this.desc = desc;
    this.cover = cover;
    this.author = author;
    this.time = time;
    this.link = link;
  }
}
