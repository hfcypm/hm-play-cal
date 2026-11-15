/**
 * Banner UI 模型：界面按需要设计字段，不照搬服务端
 * 由 BannerRepository 从 BannerDto 转换而来，只被 ViewModel 持有
 */
export class Banner {
  readonly id: number;
  readonly title: string;
  readonly imageUrl: string;
  readonly link: string;

  constructor(id: number, title: string, imageUrl: string, link: string) {
    this.id = id;
    this.title = title;
    this.imageUrl = imageUrl;
    this.link = link;
  }
}
