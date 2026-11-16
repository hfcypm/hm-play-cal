/**
 * 项目分类 UI 模型：tab 渲染用（id 即列表接口的 cid 参数）
 */
export class ProjectTab {
  id: number;
  name: string;

  constructor(id: number, name: string) {
    this.id = id;
    this.name = name;
  }
}
