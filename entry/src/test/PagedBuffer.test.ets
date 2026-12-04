import { describe, it, expect } from '@ohos/hypium';
import { PagedBuffer, PageBatch } from '../main/ets/common/PagedBuffer';

/**
 * 假取页器：按页码返回预置页序列，记录被调页码（验证补拉节奏）
 * 超出预置范围返回空页 + over=true（模拟数据到底）
 */
class FakePageSource {
  readonly pages: PageBatch<string>[] = [];
  readonly calls: number[] = [];

  constructor(pageCount: number, itemsPerPage: number, lastOver: boolean) {
    for (let i = 0; i < pageCount; i++) {
      const items: string[] = [];
      for (let j = 0; j < itemsPerPage; j++) {
        items.push(`p${i}i${j}`);
      }
      this.pages.push(new PageBatch<string>(items, lastOver && i === pageCount - 1));
    }
  }

  load(page: number): Promise<PageBatch<string>> {
    this.calls.push(page);
    if (page >= 0 && page < this.pages.length) {
      return Promise.resolve(this.pages[page]);
    }
    const empty: string[] = [];
    return Promise.resolve(new PageBatch<string>(empty, true));
  }
}

/**
 * PagedBuffer 分页缓冲器单元测试：跨页补拉、到底封口、空页防御、reset、hasMore 语义
 */
export default function pagedBufferTests() {
  describe('pagedBufferTests', () => {
    it('take_fills_across_pages_and_keeps_remainder', 0, async () => {
      //每页 20 条：take(30) 需补拉 2 页，剩 10 条留库存
      const source: FakePageSource = new FakePageSource(5, 20, false);
      const buffer: PagedBuffer<string> =
        new PagedBuffer<string>((page: number): Promise<PageBatch<string>> => source.load(page));
      const first: string[] = await buffer.take(30);
      expect(first.length).assertEqual(30);
      expect(source.calls.length).assertEqual(2);
      expect(source.calls[0]).assertEqual(0);
      expect(source.calls[1]).assertEqual(1);
      //再 take(10)：库存刚好够，不发新请求
      const second: string[] = await buffer.take(10);
      expect(second.length).assertEqual(10);
      expect(source.calls.length).assertEqual(2);
      expect(second[0]).assertEqual('p1i10');
    });

    it('take_stops_fetching_on_over_flag', 0, async () => {
      //3 页共 30 条、末页 over=true：take(100) 拉完 3 页即封口，返回实际条数
      const source: FakePageSource = new FakePageSource(3, 10, true);
      const buffer: PagedBuffer<string> =
        new PagedBuffer<string>((page: number): Promise<PageBatch<string>> => source.load(page));
      const all: string[] = await buffer.take(100);
      expect(all.length).assertEqual(30);
      expect(source.calls.length).assertEqual(3);
      expect(buffer.hasMore()).assertFalse();
    });

    it('empty_page_seals_buffer', 0, async () => {
      //over=false 却返回空页：封口避免触底死循环
      const source: FakePageSource = new FakePageSource(0, 0, false);
      const buffer: PagedBuffer<string> =
        new PagedBuffer<string>((page: number): Promise<PageBatch<string>> => source.load(page));
      const items: string[] = await buffer.take(10);
      expect(items.length).assertEqual(0);
      expect(source.calls.length).assertEqual(1);
      expect(buffer.hasMore()).assertFalse();
    });

    it('take_returns_fewer_when_exhausted', 0, async () => {
      //库存耗尽后 take 返回不足 count 的空结果（调用方按 hasMore=false 收起 footer）
      const source: FakePageSource = new FakePageSource(1, 5, true);
      const buffer: PagedBuffer<string> =
        new PagedBuffer<string>((page: number): Promise<PageBatch<string>> => source.load(page));
      const first: string[] = await buffer.take(5);
      expect(first.length).assertEqual(5);
      const again: string[] = await buffer.take(5);
      expect(again.length).assertEqual(0);
      expect(buffer.hasMore()).assertFalse();
    });

    it('reset_clears_buffer_and_page_cursor', 0, async () => {
      const source: FakePageSource = new FakePageSource(3, 10, true);
      const buffer: PagedBuffer<string> =
        new PagedBuffer<string>((page: number): Promise<PageBatch<string>> => source.load(page));
      await buffer.take(10);
      buffer.reset();
      expect(buffer.hasMore()).assertTrue();
      //reset 后页码归零重新拉
      const items: string[] = await buffer.take(10);
      expect(items.length).assertEqual(10);
      expect(items[0]).assertEqual('p0i0');
    });

    it('has_more_true_while_buffer_non_empty', 0, async () => {
      //未到底且库存非空：hasMore 恒 true（下拉刷新后仍有货的场景）
      const source: FakePageSource = new FakePageSource(2, 20, false);
      const buffer: PagedBuffer<string> =
        new PagedBuffer<string>((page: number): Promise<PageBatch<string>> => source.load(page));
      await buffer.take(30);
      expect(buffer.hasMore()).assertTrue();
    });
  });
}
