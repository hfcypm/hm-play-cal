import { HomeItem, HomeItemType } from './HomeItem';
import { Banner } from '../Banner';

/**
 * banner 列表项：key 基于内容（banner id 序列）
 * 内容变化 → key 变化 → ForEach 重建 Swiper 拉到新数据（同 key 复用不会更新普通成员）
 */
export class BannerItem extends HomeItem {
  readonly banners: Banner[];

  constructor(banners: Banner[]) {
    super(HomeItemType.BANNER);
    this.banners = banners;
  }

  key(): string {
    const ids: string[] = [];
    for (const banner of this.banners) {
      ids.push(`${banner.id}`);
    }
    return `banner-${ids.join('-')}`;
  }
}
