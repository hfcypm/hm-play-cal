import { TreeSection } from './TreeSection';

/**
 * 体系一级分类 UI 模型：黑板报宫格卡的数据源
 * sections 为该分类下的全部二级目录（点击宫格进详情页按二级切换文章列表）
 */
export class TreeChapter {
  id: number;
  name: string;
  sections: TreeSection[];

  constructor(id: number, name: string, sections: TreeSection[]) {
    this.id = id;
    this.name = name;
    this.sections = sections;
  }
}
