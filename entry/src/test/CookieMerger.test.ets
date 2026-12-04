import { describe, it, expect } from '@ohos/hypium';
import { mergeSetCookieLines, cookieHeaderFromStored }
  from '../main/ets/common/CookieMerger';

//确定性时间基准：合并/读取都注入该时间，过期行为可精确断言
const NOW: number = 1760000000000;
const MINUTE: number = 60 * 1000;

/**
 * CookieMerger 纯函数单元测试：set-cookie 合并语义 + 过期生命周期 + 旧格式迁移
 * 断言统一经 cookieHeaderFromStored 读回有效请求头（持久化 JSON 为内部格式，不直接断言字符串）
 */
export default function cookieMergerTests() {
  describe('cookieMergerTests', () => {
    it('merge_new_cookies_joined_by_semicolon', 0, () => {
      const merged: string =
        mergeSetCookieLines('', ['loginUserName=zhangsan; Path=/', 'token_pass=abc; Path=/'], NOW);
      const header: string = cookieHeaderFromStored(merged, NOW);
      expect(header).assertEqual('loginUserName=zhangsan; token_pass=abc');
    });

    it('merge_overrides_same_name_keeps_position', 0, () => {
      const first: string = mergeSetCookieLines('', ['loginUserName=old', 'token_pass=abc'], NOW);
      const merged: string = mergeSetCookieLines(first, ['loginUserName=new'], NOW);
      expect(cookieHeaderFromStored(merged, NOW)).assertEqual('loginUserName=new; token_pass=abc');
    });

    it('merge_empty_value_deletes_cookie', 0, () => {
      const first: string = mergeSetCookieLines('', ['loginUserName=zhangsan', 'token_pass=abc'], NOW);
      const merged: string = mergeSetCookieLines(first, ['token_pass='], NOW);
      expect(cookieHeaderFromStored(merged, NOW)).assertEqual('loginUserName=zhangsan');
    });

    it('merge_quoted_empty_value_deletes_cookie', 0, () => {
      //wanandroid logout 约定：值置 '""' 表示删除
      const first: string = mergeSetCookieLines('', ['loginUserName=zhangsan'], NOW);
      const merged: string = mergeSetCookieLines(first, ['loginUserName=""'], NOW);
      expect(merged).assertEqual('');
      expect(cookieHeaderFromStored(merged, NOW)).assertEqual('');
    });

    it('merge_skips_malformed_lines', 0, () => {
      //无 '=' 与以 '=' 开头的畸形行跳过，合法行保留
      const merged: string = mergeSetCookieLines('', ['novalue', '=orphan', 'a=1'], NOW);
      expect(cookieHeaderFromStored(merged, NOW)).assertEqual('a=1');
    });

    it('merge_stored_malformed_segment_skipped', 0, () => {
      //旧版明文中的无键值段（'junk'）解析时跳过，不进入结果
      const merged: string = mergeSetCookieLines('junk; a=1', [], NOW);
      expect(cookieHeaderFromStored(merged, NOW)).assertEqual('a=1');
    });

    it('merge_all_deleted_returns_empty', 0, () => {
      const first: string = mergeSetCookieLines('', ['a=1', 'b=2'], NOW);
      const merged: string = mergeSetCookieLines(first, ['a=; b='], NOW);
      expect(merged).assertEqual('');
    });

    it('merge_value_containing_equals_sign', 0, () => {
      //值里带 '='（base64 尾填充）：只按第一个 '=' 分键值
      const merged: string = mergeSetCookieLines('', ['token=ab=cd='], NOW);
      expect(cookieHeaderFromStored(merged, NOW)).assertEqual('token=ab=cd=');
    });

    it('merge_trim_whitespace', 0, () => {
      const merged: string = mergeSetCookieLines(' a = 1 ; b=2', [' c=3 '], NOW);
      expect(cookieHeaderFromStored(merged, NOW)).assertEqual('a=1; b=2; c=3');
    });

    it('migrate_legacy_plain_text_stored', 0, () => {
      //旧版明文持久化格式自动迁移：旧 cookie 保留（视为持久）+ 新 cookie 合并
      const merged: string = mergeSetCookieLines('old=1; new=2', ['x=3'], NOW);
      expect(cookieHeaderFromStored(merged, NOW)).assertEqual('old=1; new=2; x=3');
    });

    it('max_age_zero_deletes_cookie', 0, () => {
      const first: string = mergeSetCookieLines('', ['d=1; Max-Age=60'], NOW);
      const merged: string = mergeSetCookieLines(first, ['d=1; Max-Age=0'], NOW);
      expect(merged).assertEqual('');
    });

    it('max_age_expiry_enforced_on_read', 0, () => {
      //未到期可读；过期后读取侧过滤（无需等待再次合并）
      const stored: string = mergeSetCookieLines('', ['e=1; Max-Age=1'], NOW);
      expect(cookieHeaderFromStored(stored, NOW + 30 * 1000)).assertEqual('e=1');
      expect(cookieHeaderFromStored(stored, NOW + 2 * MINUTE)).assertEqual('');
    });

    it('expires_past_date_deletes_at_merge', 0, () => {
      const merged: string =
        mergeSetCookieLines('', ['f=1; Expires=Wed, 21 Oct 2015 07:28:00 GMT'], NOW);
      expect(merged).assertEqual('');
    });

    it('expires_future_date_kept', 0, () => {
      const merged: string =
        mergeSetCookieLines('', ['f=1; Expires=Wed, 21 Oct 2099 07:28:00 GMT'], NOW);
      expect(cookieHeaderFromStored(merged, NOW)).assertEqual('f=1');
    });

    it('expired_entries_not_persisted_on_merge', 0, () => {
      //合并时已带过期条目的存量记录：过期者不落盘，存活者保留
      const old: string = mergeSetCookieLines('', ['g=1; Max-Age=1', 'h=2'], NOW);
      const merged: string = mergeSetCookieLines(old, ['i=3'], NOW + 2 * MINUTE);
      expect(cookieHeaderFromStored(merged, NOW + 2 * MINUTE)).assertEqual('h=2; i=3');
    });

    it('corrupt_stored_treated_as_empty', 0, () => {
      //损坏的持久化数据（合法 JSON 前缀但结构不符/截断）不崩溃，按无 cookie 处理
      const broken: string = '{"a":{"value":123,"expiresAt":"x"}}';
      expect(cookieHeaderFromStored(broken, NOW)).assertEqual('');
      const merged: string = mergeSetCookieLines('{"truncated":', ['j=1'], NOW);
      expect(cookieHeaderFromStored(merged, NOW)).assertEqual('j=1');
    });
  });
}
