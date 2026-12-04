import { describe, it, expect } from '@ohos/hypium';
import { mergeSetCookieLines } from '../main/ets/common/CookieMerger';

/**
 * CookieMerger 纯函数单元测试：set-cookie 合并语义
 * 覆盖：新 cookie 合并、同名覆盖、空值/引号空值删除、畸形行跳过、全删返回空串
 */
export default function cookieMergerTests() {
  describe('cookieMergerTests', () => {
    it('merge_new_cookies_joined_by_semicolon', 0, () => {
      const merged: string =
        mergeSetCookieLines('', ['loginUserName=zhangsan; Path=/', 'token_pass=abc; Path=/']);
      expect(merged).assertEqual('loginUserName=zhangsan; token_pass=abc');
    });

    it('merge_overrides_same_name_keeps_position', 0, () => {
      const merged: string =
        mergeSetCookieLines('loginUserName=old; token_pass=abc', ['loginUserName=new']);
      expect(merged).assertEqual('loginUserName=new; token_pass=abc');
    });

    it('merge_empty_value_deletes_cookie', 0, () => {
      const merged: string =
        mergeSetCookieLines('loginUserName=zhangsan; token_pass=abc', ['token_pass=']);
      expect(merged).assertEqual('loginUserName=zhangsan');
    });

    it('merge_quoted_empty_value_deletes_cookie', 0, () => {
      //wanandroid logout 约定：值置 '""' 表示删除
      const merged: string = mergeSetCookieLines('loginUserName=zhangsan', ['loginUserName=""']);
      expect(merged).assertEqual('');
    });

    it('merge_skips_malformed_lines', 0, () => {
      //无 '=' 与以 '=' 开头的畸形行跳过，合法行保留
      const merged: string = mergeSetCookieLines('', ['novalue', '=orphan', 'a=1']);
      expect(merged).assertEqual('a=1');
    });

    it('merge_stored_malformed_segment_skipped', 0, () => {
      //现有串中的无键值段（'junk'）解析时跳过，不进入结果
      const merged: string = mergeSetCookieLines('junk; a=1', []);
      expect(merged).assertEqual('a=1');
    });

    it('merge_all_deleted_returns_empty', 0, () => {
      const merged: string = mergeSetCookieLines('a=1; b=2', ['a=; b=']);
      expect(merged).assertEqual('');
    });

    it('merge_value_containing_equals_sign', 0, () => {
      //值里带 '='（base64 尾填充）：只按第一个 '=' 分键值
      const merged: string = mergeSetCookieLines('', ['token=ab=cd=']);
      expect(merged).assertEqual('token=ab=cd=');
    });

    it('merge_trim_whitespace', 0, () => {
      const merged: string = mergeSetCookieLines(' a = 1 ; b=2', [' c=3 ']);
      expect(merged).assertEqual('a=1; b=2; c=3');
    });
  });
}
