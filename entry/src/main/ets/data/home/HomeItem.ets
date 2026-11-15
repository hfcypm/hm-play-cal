/**
 * 首页列表 item 基类：多类型列表（banner/文章）的统一数据源
 * 子类通过 key() 提供 ForEach 稳定键；渲染层用 instanceof 收窄类型分发
 */
export enum HomeItemType {
  BANNER,
  ARTICLE
}

export abstract class HomeItem {
  readonly type: HomeItemType;

  constructor(type: HomeItemType) {
    this.type = type;
  }

  abstract key(): string;
}
