import { describe, it, expect } from '@ohos/hypium';
import { User } from '../main/ets/data/user/User';
import { UserDto } from '../main/ets/data/user/UserDto';
import { CoinInfoDto } from '../main/ets/data/user/CoinInfoDto';
import { UserInfoPageDto } from '../main/ets/data/user/UserInfoPageDto';

/**
 * User 模型单元测试：JSON 持久化往返与防御、DTO 扁平化、展示名兜底
 */
export default function userModelTests() {
  describe('userModelTests', () => {
    it('json_round_trip_keeps_all_fields', 0, () => {
      const user: User = new User(1, 'zhangsan', '张三', 'z@san.com', 'icon.png', 100, 3, 42);
      const restored: User | null = User.fromJson(user.toJson());
      if (restored === null) {
        expect(false).assertTrue();
        return;
      }
      expect(restored.id).assertEqual(1);
      expect(restored.username).assertEqual('zhangsan');
      expect(restored.nickname).assertEqual('张三');
      expect(restored.email).assertEqual('z@san.com');
      expect(restored.icon).assertEqual('icon.png');
      expect(restored.coinCount).assertEqual(100);
      expect(restored.level).assertEqual(3);
      expect(restored.rank).assertEqual(42);
    });

    it('from_json_invalid_returns_null', 0, () => {
      //非法 JSON / 缺 username / 空 username 均判为结构不符，按未登录处理
      expect(User.fromJson('not json')).assertNull();
      expect(User.fromJson('{}')).assertNull();
      expect(User.fromJson('{"username":""}')).assertNull();
    });

    it('from_json_partial_fields_use_defaults', 0, () => {
      const user: User | null = User.fromJson('{"username":"lisi"}');
      if (user === null) {
        expect(false).assertTrue();
        return;
      }
      expect(user.id).assertEqual(0);
      expect(user.nickname).assertEqual('');
      expect(user.coinCount).assertEqual(0);
      expect(user.rank).assertEqual(0);
    });

    it('from_info_flattens_nested_dto', 0, () => {
      const page: UserInfoPageDto = new UserInfoPageDto();
      const info: UserDto = new UserDto();
      info.id = 9;
      info.username = 'wangwu';
      info.nickname = 'Wang Wu';
      info.email = 'w@wu.com';
      info.icon = 'w.png';
      const coin: CoinInfoDto = new CoinInfoDto();
      coin.coinCount = 7;
      coin.level = 2;
      coin.rank = 33;
      page.userInfo = info;
      page.coinInfo = coin;
      const user: User = User.fromInfo(page);
      expect(user.id).assertEqual(9);
      expect(user.username).assertEqual('wangwu');
      expect(user.nickname).assertEqual('Wang Wu');
      expect(user.coinCount).assertEqual(7);
      expect(user.level).assertEqual(2);
      expect(user.rank).assertEqual(33);
    });

    it('from_info_missing_sections_use_defaults', 0, () => {
      //coinInfo/userInfo 均为 null：兜底空 DTO，不崩溃
      const user: User = User.fromInfo(new UserInfoPageDto());
      expect(user.id).assertEqual(0);
      expect(user.username).assertEqual('');
      expect(user.coinCount).assertEqual(0);
    });

    it('display_name_prefers_nickname_then_username', 0, () => {
      const withNick: User = new User(1, 'u1', 'nick', '', '', 0, 0, 0);
      expect(withNick.displayName()).assertEqual('nick');
      const noNick: User = new User(2, 'u2', '', '', '', 0, 0, 0);
      expect(noNick.displayName()).assertEqual('u2');
    });
  });
}
