import { treeRepo } from '../data/tree/TreeRepository';
import { TreeChapter } from '../data/tree/TreeChapter';
import { errorDisplayText } from '../common/ErrorText';

/**
 * 体系页 ViewModel：一级分类全量加载（接口无分页），黑板报宫格渲染
 * 体系数据量小（十几个一级目录），Grid 全量渲染即可，无需 LazyForEach/IDataSource
 * 失败保留旧数据完整可用，仅记录错误文案（下拉刷新可重试）
 */
@Observed
export class TreeViewModel {
  chapters: TreeChapter[] = [];
  errorMsg: ResourceStr = '';

  async load(): Promise<void> {
    this.errorMsg = '';
    try {
      this.chapters = await treeRepo.getTrees();
    } catch (error) {
      this.errorMsg = errorDisplayText(error);
    }
  }
}
