import { ArticleDto } from './ArticleDto';

/**
 * 文章分页 DTO：/article/list/{page}/json → data 节点
 * over=true 表示当前页是最后一页；curPage 为服务端回传的"当前页+1"
 */
export class ArticlePageDto {
  curPage: number = 0;
  over: boolean = false;
  size: number = 0;
  pageCount: number = 0;
  total: number = 0;
  datas: ArticleDto[] = [];
}
