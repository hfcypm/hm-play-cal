import { HttpError, HttpErrorKind } from 'network';
import { wanClient } from '../common/ApiClient';
import { PageBatch } from '../common/PagedBuffer';
import { WanResult } from './WanResult';
import { ArticlePageDto } from './ArticlePageDto';
import { Article } from './Article';
import { mapArticle } from './ArticleMapper';

/**
 * 首页文章分页取页器：页码从 0 起，注入 PagedBuffer 使用
 * 业务失败（errorCode≠0）/数据为空抛 HttpError；over 透传"是否最后一页"
 */
export async function loadArticlePage(page: number): Promise<PageBatch<Article>> {
  const result: WanResult<ArticlePageDto> =
    await wanClient.getForObject<WanResult<ArticlePageDto>>(`/article/list/${page}/json`);
  if (result.errorCode !== 0) {
    throw new HttpError(HttpErrorKind.UNKNOWN, result.errorCode, result.errorMsg);
  }
  if (result.data === null || result.data === undefined ||
    result.data.datas === null || result.data.datas === undefined) {
    throw new HttpError(HttpErrorKind.PARSE, -1, '文章数据为空');
  }
  const articles: Article[] = [];
  for (const dto of result.data.datas) {
    articles.push(mapArticle(dto));
  }
  return new PageBatch<Article>(articles, result.data.over);
}
