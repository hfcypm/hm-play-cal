/**
 * 项目列表 DTO：/project/list/{page}/json?cid=xx → data.datas 数组元素
 * envelopePic 为项目封面图；author 空时由仓库取 shareUser 兜底
 */
export class ProjectDto {
  id: number = 0;
  title: string = '';
  desc: string = '';
  envelopePic: string = '';
  author: string = '';
  shareUser: string = '';
  niceDate: string = '';
  link: string = '';
}
