/**
 * 文章列表 DTO：服务端原始字段（/article/list/{page}/json → data.datas 数组元素）
 * 只挑 UI 用到的字段，字段名与 JSON 键一字不差
 */
export class ArticleDto {
  id: number = 0;
  title: string = '';
  author: string = '';
  shareUser: string = '';
  superChapterName: string = '';
  chapterName: string = '';
  niceDate: string = '';
  desc: string = '';
  link: string = '';
}
