import { ArticleDto } from './ArticleDto';
import { Article } from './Article';

/**
 * 文章 DTO → UI 模型转换（首页/体系文章列表共用，转换唯一发生地）：
 * author 兜底（author 空取 shareUser，都空取"匿名作者"）、chapter 拼接
 */
export function mapArticle(dto: ArticleDto): Article {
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
