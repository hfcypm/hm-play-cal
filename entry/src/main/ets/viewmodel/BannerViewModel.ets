import { HttpError } from 'network';
import { BannerRepository, bannerRepo } from '../data/BannerRepository';
import { Banner } from '../data/Banner';

/**
 * Banner ViewModel：UI 状态容器（@Observed 配合子组件 @ObjectLink 做属性级观察）
 * 只暴露状态字段 + 动作方法，不知道任何 UI 组件的存在
 */
@Observed
export class BannerViewModel {
  loading: boolean = false;
  errorMsg: string = '';
  banners: Banner[] = [];

  async load(): Promise<void> {
    this.loading = true;
    this.errorMsg = '';
    try {
      this.banners = await bannerRepo.getBanners();
    } catch (error) {
      //框架与仓库的失败已统一收敛为 HttpError，这里只需转文案
      this.errorMsg = (error as HttpError).toString();
    } finally {
      this.loading = false;
    }
  }
}
