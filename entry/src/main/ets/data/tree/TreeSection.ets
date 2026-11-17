/**
 * 体系二级目录 UI 模型：文章列表接口的 cid 来源（/article/list/{page}/json?cid=xx）
 */
export class TreeSection {
  id: number;
  name: string;

  constructor(id: number, name: string) {
    this.id = id;
    this.name = name;
  }
}
