/**
 * 全局尺寸常量：多页面耦合的数值单一事实来源
 * 悬浮底栏与列表 footer/滚动留白的咬合关系（底栏高+离底距离=内容让位高度）原先靠各页
 * 注释互相咬合、数值散落 4+ 个文件，收口于此——改底栏尺寸只动这里
 */
export class Dimens {
  /** 悬浮胶囊底栏：内容高度 */
  static readonly BOTTOM_BAR_HEIGHT: number = 60;
  /** 悬浮胶囊底栏：内边距 */
  static readonly BOTTOM_BAR_PADDING: number = 6;
  /** 悬浮胶囊底栏：选择滑块高度（= 栏高 - 2×内边距） */
  static readonly PILL_HEIGHT: number = Dimens.BOTTOM_BAR_HEIGHT - 2 * Dimens.BOTTOM_BAR_PADDING;
  /** 悬浮胶囊底栏：距屏幕底部距离 */
  static readonly BOTTOM_BAR_MARGIN_BOTTOM: number = 12;
  /** 悬浮胶囊底栏：占用总垂直空间（栏高 + 离底距离），页面内容/列表留白按此让位 */
  static readonly BOTTOM_BAR_TOTAL_HEIGHT: number =
    Dimens.BOTTOM_BAR_HEIGHT + Dimens.BOTTOM_BAR_MARGIN_BOTTOM;
  /** 内容与底栏之间的视觉间距（Mine 页退出按钮距底 = 总高 + 此间距） */
  static readonly BOTTOM_BAR_TOP_GAP: number = 12;
  /** 悬浮胶囊底栏·收缩态：内容高度（上划时压缩，隐藏文字、滑块等比变矮） */
  static readonly COLLAPSED_BAR_HEIGHT: number = 46;
  /** 悬浮胶囊底栏·收缩态：内边距（滑块高 = 46 - 2×4 = 38） */
  static readonly COLLAPSED_BAR_PADDING: number = 4;
  /** 列表 footer 三态槽位固定高度（加载/到底/空置原位切换，不产生插入位移） */
  static readonly LIST_FOOTER_HEIGHT: number = 48;
}
