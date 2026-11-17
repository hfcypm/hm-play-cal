import { CoinInfoDto } from './CoinInfoDto';
import { UserDto } from './UserDto';

/**
 * 用户信息接口响应 data 节点：{ coinInfo, userInfo } 嵌套结构
 * （不是扁平结构，coinInfo 与 userInfo 各管各的字段）
 */
export class UserInfoPageDto {
  coinInfo: CoinInfoDto | null = null;
  userInfo: UserDto | null = null;
}
