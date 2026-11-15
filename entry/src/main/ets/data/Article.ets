/**
 * 文章 UI 模型：@Observed 配合列表项子组件 @ObjectLink
 * author 已做兜底（author 空取 shareUser，都空取"匿名作者"），chapter 已拼接
 */
@Observed
export class Article {
  id: number;
  title: string;
  author: string;
  chapter: string;
  time: string;
  desc: string;
  link: string;

  constructor(id: number, title: string, author: string, chapter: string,
    time: string, desc: string, link: string) {
    this.id = id;
    this.title = title;
    this.author = author;
    this.chapter = chapter;
    this.time = time;
    this.desc = desc;
    this.link = link;
  }
}
