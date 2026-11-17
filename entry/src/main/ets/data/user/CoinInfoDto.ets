/**
 * 积分信息 DTO：wanandroid /user/lg/userinfo/json 的 coinInfo 节点
 * 积分/等级/排名三项统计 + 归属用户
 */
export class CoinInfoDto {
  coinCount: number = 0;
  level: number = 0;
  rank: number = 0;
  userId: number = 0;
  username: string = '';
}
