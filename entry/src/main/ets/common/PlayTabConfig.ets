import { util } from '@kit.ArkTS';
import { common } from '@kit.AbilityKit';
import { BusinessError } from '@kit.BasicServicesKit';
import { hilog } from '@kit.PerformanceAnalysisKit';

const TAG: string = 'PlayTabConfig';

/** rawfile/play_tabs.json 单条页签的原始结构（JSON.parse 一次性收窄用） */
interface PlayTabRawItem {
  title?: string;
  icon?: string;
  page?: string;
}

/** play_tabs.json 顶层结构 */
interface PlayTabConfigRaw {
  tabs?: PlayTabRawItem[];
}

/** icon 名 → 编译期 $r 资源注册表
 * 为什么不用 getDrawableDescriptorByName：DrawableDescriptor 渲染走 getPixelMap() 像素路径，
 * SVG 解不出像素导致 Image 空白；$r 资源走矢量渲染，SVG 图标 + fillColor 染色均可用
 */
const TAB_ICONS: Record<string, Resource> = {
  'tab_article': $r('app.media.tab_article'),
  'tab_project': $r('app.media.tab_project'),
  'tab_account': $r('app.media.tab_account'),
  'tab_system': $r('app.media.tab_system'),
  'tab_mine': $r('app.media.tab_mine')
};

/** title 资源名 → 编译期 $r 字符串资源注册表：页签标题多语言化（base 中文 / en_US 英文） */
const TAB_TITLES: Record<string, Resource> = {
  'tab_home': $r('app.string.tab_home'),
  'tab_project': $r('app.string.tab_project'),
  'tab_official': $r('app.string.tab_official'),
  'tab_system': $r('app.string.tab_system'),
  'tab_mine': $r('app.string.tab_mine')
};

/** 页签配置建模：标题（多语言资源）+ 图标 + 页面分发键，配合 ForEach 批量生成 TabContent */
export class TabItem {
  readonly title: Resource;
  readonly icon: Resource;
  readonly page: string;

  constructor(title: Resource, icon: Resource, page: string) {
    this.title = title;
    this.icon = icon;
    this.page = page;
  }
}

/**
 * 读取 rawfile/play_tabs.json 页签配置（标题/图标/顺序/页面键全部由配置驱动）
 * - icon 填 media 资源名（不含 app.media. 前缀），经 TAB_ICONS 注册表映射为编译期 $r 资源
 * - title/icon/page 任一字段缺失、类型不符或图标名未注册：跳过该条并打日志
 * - 整体读取/解析失败：返回空数组并打日志
 * - 新增页签：json 加一条 + media 放单色 SVG + TAB_ICONS 加一行 + PlayHM.TabPageBuild 加一个分支
 */
export function loadPlayTabs(context: common.Context): TabItem[] {
  try {
    const raw: Uint8Array = context.resourceManager.getRawFileContentSync('play_tabs.json');
    const text: string = new util.TextDecoder('utf-8').decodeToString(raw);
    const config: PlayTabConfigRaw = JSON.parse(text) as PlayTabConfigRaw;
    const rawTabs: PlayTabRawItem[] = config.tabs ?? [];
    const tabs: TabItem[] = [];
    for (const rawItem of rawTabs) {
      if (!rawItem || typeof rawItem.title !== 'string' || typeof rawItem.icon !== 'string'
        || typeof rawItem.page !== 'string') {
        hilog.warn(0x0000, TAG, 'skip tab entry: title/icon/page missing or wrong type');
        continue;
      }
      const icon: Resource | undefined = TAB_ICONS[rawItem.icon];
      const title: Resource | undefined = TAB_TITLES[rawItem.title];
      if (icon && title) {
        tabs.push(new TabItem(title, icon, rawItem.page));
      } else {
        hilog.warn(0x0000, TAG, `skip tab "${rawItem.title}": icon or title not registered`);
      }
    }
    return tabs;
  } catch (error) {
    const err: BusinessError = error as BusinessError;
    hilog.error(0x0000, TAG, `load play_tabs.json failed, code: ${err.code}, msg: ${err.message}`);
    const empty: TabItem[] = [];
    return empty;
  }
}
