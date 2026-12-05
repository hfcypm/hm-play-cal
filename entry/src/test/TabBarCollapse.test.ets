import { describe, it, expect } from '@ohos/hypium';
import { TabBarCollapse } from '../main/ets/common/TabBarCollapse';

/**
 * 底栏收缩信号总线测试：
 * 派生阈值 / 注册即时回调 / 边缘触发（同值不重复通知）/ 退订 / 复位
 */
export default function tabBarCollapseTests() {
  describe('tabBarCollapseTests', () => {
    it('derive_threshold_boundary', 0, () => {
      expect(TabBarCollapse.deriveCollapsed(0)).assertFalse();
      expect(TabBarCollapse.deriveCollapsed(TabBarCollapse.COLLAPSE_OFFSET)).assertFalse();
      expect(TabBarCollapse.deriveCollapsed(TabBarCollapse.COLLAPSE_OFFSET + 1)).assertTrue();
      expect(TabBarCollapse.deriveCollapsed(9999)).assertTrue();
    });

    it('subscribe_notifies_current_state_immediately', 0, () => {
      const bus: TabBarCollapse = new TabBarCollapse();
      let seen: boolean = true; // 故意置反：验证 subscribe 立即回调 false
      bus.subscribe((collapsed: boolean): void => {
        seen = collapsed;
      });
      expect(seen).assertFalse();
    });

    it('edge_trigger_only_fires_on_state_change', 0, () => {
      const bus: TabBarCollapse = new TabBarCollapse();
      let count: number = 0;
      const listener = (_collapsed: boolean): void => {
        count += 1;
      };
      bus.subscribe(listener); // 注册即时回调一次
      expect(count).assertEqual(1);
      bus.report(100); // false → true：触发
      expect(count).assertEqual(2);
      bus.report(200); // true → true：不触发
      expect(count).assertEqual(2);
      bus.report(10); // true → false：触发
      expect(count).assertEqual(3);
      bus.unsubscribe(listener);
      bus.report(100); // 已退订：不再触发
      expect(count).assertEqual(3);
    });

    it('reset_restores_expanded', 0, () => {
      const bus: TabBarCollapse = new TabBarCollapse();
      bus.report(999);
      expect(bus.isCollapsed()).assertTrue();
      bus.reset();
      expect(bus.isCollapsed()).assertFalse();
    });

    it('unsubscribe_unknown_listener_is_noop', 0, () => {
      const bus: TabBarCollapse = new TabBarCollapse();
      bus.unsubscribe((_collapsed: boolean): void => {
      });
      expect(bus.isCollapsed()).assertFalse();
    });
  });
}
