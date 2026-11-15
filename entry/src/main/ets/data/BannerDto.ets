/**
 * banner 接口 DTO：服务端原始字段（/banner/json 的 data 数组元素）
 * 字段名与 JSON 键完全一致，仅作 JSON.parse 的映射目标，不直接进 UI
 */
export class BannerDto {
  desc: string = '';
  id: number = 0;
  imagePath: string = '';
  isVisible: number = 1;
  order: number = 0;
  title: string = '';
  type: number = 0;
  url: string = '';
}
