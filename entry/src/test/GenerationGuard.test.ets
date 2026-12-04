import { describe, it, expect } from '@ohos/hypium';
import { GenerationGuard } from '../main/ets/common/GenerationGuard';

/**
 * GenerationGuard 代际守卫单元测试：
 * refresh 与 loadMore 交错时"旧响应丢弃"的核心不变量
 */
export default function generationGuardTests() {
  describe('generationGuardTests', () => {
    it('fresh_guard_current_is_zero_and_not_stale', 0, () => {
      const guard: GenerationGuard = new GenerationGuard();
      expect(guard.current()).assertEqual(0);
      expect(guard.isStale(0)).assertFalse();
    });

    it('begin_returns_increasing_generations', 0, () => {
      const guard: GenerationGuard = new GenerationGuard();
      expect(guard.begin()).assertEqual(1);
      expect(guard.begin()).assertEqual(2);
      expect(guard.current()).assertEqual(2);
    });

    it('older_generation_stale_after_new_begin', 0, () => {
      //核心场景：refresh1 请求在途时 refresh2 开始 → refresh1 的响应必须被丢弃
      const guard: GenerationGuard = new GenerationGuard();
      const gen1: number = guard.begin();
      const gen2: number = guard.begin();
      expect(guard.isStale(gen1)).assertTrue();
      expect(guard.isStale(gen2)).assertFalse();
    });

    it('load_more_captured_generation_survives_until_next_refresh', 0, () => {
      //loadMore 捕获当前代后，只要没有新 refresh，其响应不 stale
      const guard: GenerationGuard = new GenerationGuard();
      guard.begin(); //refresh 完成
      const captured: number = guard.current(); //loadMore 开始
      expect(guard.isStale(captured)).assertFalse();
      guard.begin(); //期间用户又下拉刷新
      expect(guard.isStale(captured)).assertTrue();
    });

    it('concurrent_interleavings_only_latest_valid', 0, () => {
      //多轮交错：只有最新代际存活
      const guard: GenerationGuard = new GenerationGuard();
      const gens: number[] = [];
      for (let i = 0; i < 5; i++) {
        gens.push(guard.begin());
      }
      for (let i = 0; i < 4; i++) {
        expect(guard.isStale(gens[i])).assertTrue();
      }
      expect(guard.isStale(gens[4])).assertFalse();
    });
  });
}
