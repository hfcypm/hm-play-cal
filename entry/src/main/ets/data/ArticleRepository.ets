import { HttpError, HttpErrorKind } from 'network';
import { wanClient } from '../common/ApiClient';
import { WanResult } from './WanResult';
import { ArticlePageDto } from './ArticlePageDto';
import { ArticleDto } from './ArticleDto';
import { Article } from './Article';

/** 首屏消费条数：接口每页 20 条，首屏 30 条由缓冲器内部补拉 2 页凑齐 */
export const FIRST_LOAD_COUNT: number = 30;
/** 上拉加载每次消费条数 */
export const LOAD_MORE_COUNT: number = 30;

/**
 * 文章数据仓库：分页缓冲器——接口页大小(20/页)与 UI 消费节奏(首屏30/每次15)解耦
 * take(count)：库存够直接切；不够循环补拉整页直到够数或到底
 * reset()：下拉刷新时清库存、页码归零
 */
export class ArticleRepository {
  private buffer: Article[] = [];
  private nextServerPage: number = 0;
  private ended: boolean = false;

  reset(): void {
    this.buffer = [];
    this.nextServerPage = 0;
    this.ended = false;
  }

  hasMore(): boolean {
    return this.buffer.length > 0 || !this.ended;
  }

  async take(count: number): Promise<Article[]> {
    while (this.buffer.length < count && !this.ended) {
      const pageArticles: Article[] = await this.fetchPage(this.nextServerPage);
      this.nextServerPage++;
      this.buffer = this.buffer.concat(pageArticles);
      //防御：over=false 却返回空页，封口避免死循环
      if (pageArticles.length === 0) {
        this.ended = true;
      }
    }
    const result: Article[] = this.buffer.slice(0, count);
    this.buffer = this.buffer.slice(count);
    return result;
  }

  private async fetchPage(page: number): Promise<Article[]> {
    const result: WanResult<ArticlePageDto> =
      await wanClient.getForObject<WanResult<ArticlePageDto>>(`/article/list/${page}/json`);
    if (result.errorCode !== 0) {
      throw new HttpError(HttpErrorKind.UNKNOWN, result.errorCode, result.errorMsg);
    }
    if (result.data === null || result.data === undefined ||
      result.data.datas === null || result.data.datas === undefined) {
      throw new HttpError(HttpErrorKind.PARSE, -1, '文章数据为空');
    }
    //over=true：当前页已是最后一页，拉完封口
    if (result.data.over) {
      this.ended = true;
    }
    const articles: Article[] = [];
    for (const dto of result.data.datas) {
      articles.push(this.toArticle(dto));
    }
    return articles;
  }

  //DTO→UI 模型转换唯一发生地：author 兜底、chapter 拼接
  private toArticle(dto: ArticleDto): Article {
    let author: string = dto.author;
    if (author === '') {
      author = dto.shareUser;
    }
    if (author === '') {
      author = '匿名作者';
    }
    const chapter: string = `${dto.superChapterName}/${dto.chapterName}`;
    return new Article(dto.id, dto.title, author, chapter, dto.niceDate, dto.desc, dto.link);
  }
}

export const articleRepo = new ArticleRepository();
