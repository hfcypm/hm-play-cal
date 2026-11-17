import { HttpError, HttpErrorKind } from 'network';
import { wanClient } from '../../common/ApiClient';
import { WanResult } from '../WanResult';
import { TreeDto } from './TreeDto';
import { TreeChapter } from './TreeChapter';
import { TreeSection } from './TreeSection';
import { ArticlePageDto } from '../ArticlePageDto';
import { ArticleDto } from '../ArticleDto';
import { Article } from '../Article';

/**
 * 分页大小：接口支持 page_size ∈ [1-40]，不传用默认值；一旦传入，后续分页必须恒带同值
 * 全链路恒传 30（与 ProjectRepository 同策略）：刷新/上拉页码与请求一一对应
 */
export const TREE_PAGE_SIZE: number = 30;

/**
 * 单页查询结果：articles 已转 UI 模型，over 表示是否最后一页
 */
export class TreeArticlePage {
  articles: Article[];
  over: boolean;

  constructor(articles: Article[], over: boolean) {
    this.articles = articles;
    this.over = over;
  }
}

/**
 * 体系数据仓库：一级分类树（/tree/json 无分页一次全量）+ 二级目录下文章分页（cid，页码从 0 起）
 * DTO→UI 模型转换唯一发生地
 */
export class TreeRepository {
  /** 拉取全部体系分类：一级目录 + 内嵌二级目录，一次加载无分页 */
  async getTrees(): Promise<TreeChapter[]> {
    const result: WanResult<TreeDto[]> =
      await wanClient.getForObject<WanResult<TreeDto[]>>('/tree/json');
    //wanandroid 约定 errorCode === 0 成功，业务失败统一转 HttpError 抛出
    if (result.errorCode !== 0) {
      throw new HttpError(HttpErrorKind.UNKNOWN, result.errorCode, result.errorMsg);
    }
    if (result.data === null || result.data === undefined) {
      throw new HttpError(HttpErrorKind.PARSE, -1, '体系数据为空');
    }
    const chapters: TreeChapter[] = [];
    for (const dto of result.data) {
      const sections: TreeSection[] = [];
      if (dto.children !== null && dto.children !== undefined) {
        for (const child of dto.children) {
          sections.push(new TreeSection(child.id, child.name));
        }
      }
      chapters.push(new TreeChapter(dto.id, dto.name, sections));
    }
    return chapters;
  }

  /** 二级目录下文章分页：页码从 0 开始，page_size 恒传 30（一旦传入后续分页必须恒带同值） */
  async getArticles(cid: number, page: number): Promise<TreeArticlePage> {
    const result: WanResult<ArticlePageDto> =
      await wanClient.getForObject<WanResult<ArticlePageDto>>(
        `/article/list/${page}/json?cid=${cid}&page_size=${TREE_PAGE_SIZE}`);
    if (result.errorCode !== 0) {
      throw new HttpError(HttpErrorKind.UNKNOWN, result.errorCode, result.errorMsg);
    }
    if (result.data === null || result.data === undefined ||
      result.data.datas === null || result.data.datas === undefined) {
      throw new HttpError(HttpErrorKind.PARSE, -1, '体系文章数据为空');
    }
    const articles: Article[] = [];
    for (const dto of result.data.datas) {
      articles.push(this.toArticle(dto));
    }
    return new TreeArticlePage(articles, result.data.over);
  }

  //DTO→UI 模型转换唯一发生地：author 兜底、chapter 拼接（逻辑同 ArticleRepository）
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

export const treeRepo = new TreeRepository();
