import { CoinInfoDto } from './CoinInfoDto';
import { UserDto } from './UserDto';
import { UserInfoPageDto } from './UserInfoPageDto';

/** User.toJson / fromJson 的中转结构（JSON.parse 一次性收窄用） */
interface UserRaw {
  id?: number;
  username?: string;
  nickname?: string;
  email?: string;
  icon?: string;
  coinCount?: number;
  level?: number;
  rank?: number;
}

/**
 * 用户 UI 模型：DTO → 页面可直接绑定的扁平字段（基础信息 + 积分统计合一）
 * 可序列化：toJson 持久化到 Preferences（'wan_user'），fromJson 启动时本地秒开
 */
export class User {
  readonly id: number;
  readonly username: string;
  readonly nickname: string;
  readonly email: string;
  readonly icon: string;
  readonly coinCount: number;
  readonly level: number;
  readonly rank: number;

  constructor(id: number, username: string, nickname: string, email: string,
    icon: string, coinCount: number, level: number, rank: number) {
    this.id = id;
    this.username = username;
    this.nickname = nickname;
    this.email = email;
    this.icon = icon;
    this.coinCount = coinCount;
    this.level = level;
    this.rank = rank;
  }

  /** 展示名：昵称优先，无昵称兜底用户名 */
  displayName(): string {
    return this.nickname !== '' ? this.nickname : this.username;
  }

  /** 从 userinfo 接口的嵌套 data 构建（coinInfo 提积分/等级/排名，userInfo 提基础信息） */
  static fromInfo(page: UserInfoPageDto): User {
    const info: UserDto = page.userInfo ?? new UserDto();
    const coin: CoinInfoDto = page.coinInfo ?? new CoinInfoDto();
    return new User(info.id, info.username, info.nickname, info.email, info.icon,
      coin.coinCount, coin.level, coin.rank);
  }

  /** 序列化：持久化 'wan_user' 用 */
  toJson(): string {
    return JSON.stringify(this);
  }

  /** 反序列化：结构不符（字段缺失/类型错）返回 null，调用方按未登录处理 */
  static fromJson(text: string): User | null {
    let raw: UserRaw;
    try {
      raw = JSON.parse(text) as UserRaw;
    } catch (error) {
      return null;
    }
    if (typeof raw.username !== 'string' || raw.username === '') {
      return null;
    }
    return new User(raw.id ?? 0, raw.username, raw.nickname ?? '', raw.email ?? '',
      raw.icon ?? '', raw.coinCount ?? 0, raw.level ?? 0, raw.rank ?? 0);
  }
}
