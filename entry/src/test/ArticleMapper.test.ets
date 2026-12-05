import { describe, it, expect } from '@ohos/hypium';
import { ArticleDto } from '../main/ets/data/ArticleDto';
import { Article } from '../main/ets/data/Article';
import { mapArticle } from '../main/ets/data/ArticleMapper';

function makeDto(author: string, shareUser: string): ArticleDto {
  const dto: ArticleDto = new ArticleDto();
  dto.id = 42;
  dto.title = '一篇文章';
  dto.author = author;
  dto.shareUser = shareUser;
  dto.superChapterName = '广场';
  dto.chapterName = '开源项目主Tab';
  dto.niceDate = '2024-06-01 10:00';
  dto.desc = '简介摘要';
  dto.link = 'https://www.wanandroid.com/article/123';
  return dto;
}

/**
 * 文章 DTO → UI 模型转换测试：
 * author 兜底链（author → shareUser → 匿名作者）、chapter 拼接、其余字段透传
 */
export default function articleMapperTests() {
  describe('articleMapperTests', () => {

    it('maps_all_fields', 0, () => {
      const article: Article = mapArticle(makeDto('作者甲', '分享者乙'));
      expect(article.id).assertEqual(42);
      expect(article.title).assertEqual('一篇文章');
      expect(article.author).assertEqual('作者甲');
      expect(article.chapter).assertEqual('广场/开源项目主Tab');
      expect(article.time).assertEqual('2024-06-01 10:00');
      expect(article.desc).assertEqual('简介摘要');
      expect(article.link).assertEqual('https://www.wanandroid.com/article/123');
    });

    it('author_empty_falls_back_to_share_user', 0, () => {
      //作者留空时取分享者（openid 场景常见）
      expect(mapArticle(makeDto('', '分享者乙')).author).assertEqual('分享者乙');
    });

    it('author_and_share_empty_falls_back_anonymous', 0, () => {
      //两级兜底都为空 → 匿名作者
      expect(mapArticle(makeDto('', '')).author).assertEqual('匿名作者');
    });

    it('author_prefers_author_over_share_user', 0, () => {
      //author 非空时不覆盖为 shareUser
      expect(mapArticle(makeDto('作者甲', '分享者乙')).author).assertEqual('作者甲');
    });
  });
}
