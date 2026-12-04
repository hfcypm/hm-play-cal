/**
 * 导航路由名注册表：与 resources/base/profile/router_map.json 的 name 字段一一对应
 * 代码中所有 pushPath 一律引用此处常量，消除散落各页的魔法字符串
 * （新增页面：router_map.json 加一条 + 此处加一个常量）
 */
export class Routes {
  /** Web 文章详情（play/WebDetail.ets） */
  static readonly WEB_DETAIL: string = 'WebDetail';
  /** 登录页（play/WanLogin.ets） */
  static readonly WAN_LOGIN: string = 'WanLogin';
  /** 注册页（play/WanRegister.ets） */
  static readonly WAN_REGISTER: string = 'WanRegister';
  /** 体系详情页（play/TreeDetail.ets） */
  static readonly TREE_DETAIL: string = 'TreeDetail';
}
