import { HttpError, HttpErrorKind } from 'network';
import { wanClient } from '../common/ApiClient';
import { WanResult } from './WanResult';
import { BannerDto } from './BannerDto';
import { Banner } from './Banner';

/**
 * Banner 数据仓库：取数 + DTO→UI 模型转换的唯一发生地
 * 不持有任何 UI 状态（loading 等归 ViewModel），无状态、导出单例
 */
export class BannerRepository {
  async getBanners(): Promise<Banner[]> {
    const result: WanResult<BannerDto[]> =
      await wanClient.getForObject<WanResult<BannerDto[]>>('/banner/json');
    //wanandroid 约定 errorCode === 0 成功，业务失败统一转 HttpError 抛出
    if (result.errorCode !== 0) {
      throw new HttpError(HttpErrorKind.UNKNOWN, result.errorCode, result.errorMsg);
    }
    if (result.data === null || result.data === undefined) {
      throw new HttpError(HttpErrorKind.PARSE, -1, 'banner 数据为空');
    }
    const banners: Banner[] = [];
    for (const dto of result.data) {
      banners.push(new Banner(dto.id, dto.title, dto.imagePath, dto.url));
    }
    return banners;
  }
}

export const bannerRepo = new BannerRepository();
