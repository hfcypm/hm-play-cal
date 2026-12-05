import { Article } from '../data/Article';
import { ThemeManager, ThemePalette } from '../common/ThemeManager';

import { KEY_PALETTE_EPOCH, KEY_THEME_IS_DARK } from '../common/AppStorageKeys';
/**
 * 文章卡片：标题/章节/作者-时间行（首页与体系详情列表共用）
 * 玻璃卡三件套：半透明底 + 发丝描边 + 悬浮投影（全 app 卡片语言）
 * @ObjectLink 观察 Article，为后续行内状态变化（点赞/收藏）预留
 */
@Component
export struct ArticleCard {
  @ObjectLink article: Article;
  //主题订阅：卡片配色/文字色随深浅色切换
  @StorageProp(KEY_THEME_IS_DARK) isDark: boolean = false;
  //主题/皮肤发布计数：ThemeManager 每次切换递增；pal() 读取作渲染依赖锚点，
  //保证切皮肤（深浅不变）时本组件也即时重着色
  @StorageProp(KEY_PALETTE_EPOCH) paletteEpoch: number = 0;

  build() {
    Column({ space: 6 }) {
      Text(this.article.title)
        .fontSize(15)
        .fontWeight(FontWeight.Medium)
        .fontColor(this.pal().textPrimary)
        .maxLines(2)
        .textOverflow({ overflow: TextOverflow.Ellipsis })
        .width('100%');
      Text(this.article.chapter)
        .fontSize(12)
        .fontColor(this.pal().textSecondary)
        .maxLines(1)
        .textOverflow({ overflow: TextOverflow.Ellipsis })
        .width('100%');
      Row({ space: 12 }) {
        Text(this.article.author)
          .fontSize(11)
          .fontColor(this.pal().textTertiary)
          .layoutWeight(1)
          .maxLines(1)
          .textOverflow({ overflow: TextOverflow.Ellipsis });
        Text(this.article.time)
          .fontSize(11)
          .fontColor(this.pal().textTertiary);
      }
      .width('100%');
    }
    .alignItems(HorizontalAlign.Start)
    .padding(14)
    //去掉磨砂（静态渐变背景上无视觉收益），省掉滚动时每卡每帧高斯采样；稍高不透明度补质感
    .borderRadius(16)
    .backgroundColor(this.pal().cardBg)
    .border({ width: 0.5, color: this.pal().cardBorder })
    .shadow({ radius: 10, color: this.pal().cardShadow, offsetY: 4 })
    //卡片左右边距随内容滚动，列表区域保持全幅
    .margin({ left: 12, right: 12 });
  }

  pal(): ThemePalette {
    //读取发布计数建立渲染依赖：主题/皮肤切换发布后（epoch+1）本组件重新取色
    const revision: number = this.paletteEpoch;
    return revision >= 0 && this.isDark ? ThemePalette.dark() : ThemePalette.light();
  }
}
