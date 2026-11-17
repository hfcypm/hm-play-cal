/**
 * 用户信息 DTO：wanandroid /user/lg/userinfo/json 的 userInfo 节点
 * 与服务端 JSON 键一字不差（JSON.parse 直接映射，字段名不能改）
 */
export class UserDto {
  id: number = 0;
  username: string = '';
  nickname: string = '';
  email: string = '';
  icon: string = '';
  coinCount: number = 0;
}
