import { HomeItem, HomeItemType } from './HomeItem';
import { Article } from '../Article';

/** 文章列表项：key 用文章 id，刷新/加载时同 id 复用行组件 */
export class ArticleItem extends HomeItem {
  readonly article: Article;

  constructor(article: Article) {
    super(HomeItemType.ARTICLE);
    this.article = article;
  }

  key(): string {
    return `article-${this.article.id}`;
  }
}
