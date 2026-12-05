import { ThemeManager, ThemePalette } from '../common/ThemeManager';
import { Dimens } from '../common/Dimens';

import { KEY_PALETTE_EPOCH, KEY_THEME_IS_DARK } from '../common/AppStorageKeys';
/**
 * 列表公共状态视图：加载态/错误态/列表尾部槽位/底部留白
 * 首页、项目、体系、体系详情四个列表页共用，消除各页重复的 @Builder 副本；
 * 主题订阅（@StorageProp）收敛在本组件内，宿主页面不再为状态视图配色
 */

/** 首屏加载态：居中转圈 + 加载文案 */
@Component
export struct ListLoadingView {
  //主题订阅：加载文案配色随深浅色切换
  @StorageProp(KEY_THEME_IS_DARK) isDark: boolean = false;
  //主题/皮肤发布计数：ThemeManager 每次切换递增；pal() 读取作渲染依赖锚点，
  //保证切皮肤（深浅不变）时本组件也即时重着色
  @StorageProp(KEY_PALETTE_EPOCH) paletteEpoch: number = 0;

  build() {
    Column({ space: 12 }) {
      LoadingProgress().width(40).height(40);
      Text($r('app.string.common_loading')).fontSize(14).fontColor(this.pal().textTertiary);
    }
    .width('100%')
    .layoutWeight(1)
    .justifyContent(FlexAlign.Center);
  }

  pal(): ThemePalette {
    //读取发布计数建立渲染依赖：主题/皮肤切换发布后（epoch+1）本组件重新取色
    const revision: number = this.paletteEpoch;
    return revision >= 0 && this.isDark ? ThemePalette.dark() : ThemePalette.light();
  }
}

/** 错误态：展示文案 + 重试按钮（重试动作由宿主注入，各页重试目标不同） */
@Component
export struct ListErrorView {
  //错误展示文案（errorDisplayText 产出的多语言 Resource）
  errorMsg: ResourceStr = '';
  //重试动作：宿主页面注入（刷新列表/重拉分类等）
  onRetry: () => void = () => {
  };
  //主题订阅：错误文案配色随深浅色切换
  @StorageProp(KEY_THEME_IS_DARK) isDark: boolean = false;
  //主题/皮肤发布计数：ThemeManager 每次切换递增；pal() 读取作渲染依赖锚点，
  //保证切皮肤（深浅不变）时本组件也即时重着色
  @StorageProp(KEY_PALETTE_EPOCH) paletteEpoch: number = 0;

  build() {
    Column({ space: 16 }) {
      Text(this.errorMsg)
        .fontSize(14)
        .fontColor(this.pal().textSecondary)
        .textAlign(TextAlign.Center);
      Button($r('app.string.common_retry')).onClick(() => {
        this.onRetry();
      });
    }
    .width('100%')
    .layoutWeight(1)
    .justifyContent(FlexAlign.Center);
  }

  pal(): ThemePalette {
    //读取发布计数建立渲染依赖：主题/皮肤切换发布后（epoch+1）本组件重新取色
    const revision: number = this.paletteEpoch;
    return revision >= 0 && this.isDark ? ThemePalette.dark() : ThemePalette.light();
  }
}

/**
 * 列表 footer 三态槽位：加载中 / 到底 / 空置，固定高度原位切换
 * 槽位高度恒定，loadingMore 翻转只是原位换内容，不产生列表插入位移——
 * 否则新插入的 footer 会正好落进屏幕底部悬浮栏覆盖区，spinner 被压在栏后
 */
@Component
export struct ListLoadFooter {
  //上拉加载中
  loadingMore: boolean = false;
  //是否还有更多
  hasMore: boolean = true;
  //主题订阅：footer 文案配色随深浅色切换
  @StorageProp(KEY_THEME_IS_DARK) isDark: boolean = false;
  //主题/皮肤发布计数：ThemeManager 每次切换递增；pal() 读取作渲染依赖锚点，
  //保证切皮肤（深浅不变）时本组件也即时重着色
  @StorageProp(KEY_PALETTE_EPOCH) paletteEpoch: number = 0;

  build() {
    if (this.loadingMore) {
      Row({ space: 8 }) {
        LoadingProgress().width(24).height(24);
        Text($r('app.string.common_loading')).fontSize(12).fontColor(this.pal().textTertiary);
      }
      .width('100%')
      .height(Dimens.LIST_FOOTER_HEIGHT)
      .justifyContent(FlexAlign.Center);
    } else if (!this.hasMore) {
      Row() {
        Text($r('app.string.list_no_more')).fontSize(12).fontColor(this.pal().textTertiary);
      }
      .width('100%')
      .height(Dimens.LIST_FOOTER_HEIGHT)
      .justifyContent(FlexAlign.Center);
    } else {
      //空置态：同样占固定高度，保证三态高度一致
      Row().width('100%').height(Dimens.LIST_FOOTER_HEIGHT);
    }
  }

  pal(): ThemePalette {
    //读取发布计数建立渲染依赖：主题/皮肤切换发布后（epoch+1）本组件重新取色
    const revision: number = this.paletteEpoch;
    return revision >= 0 && this.isDark ? ThemePalette.dark() : ThemePalette.light();
  }
}

/** 列表底部收尾留白：为悬浮底栏让位（总高 72），最后一个卡片可完整滚出底栏区域 */
@Component
export struct ListBottomSpacer {
  build() {
    Row().height(Dimens.BOTTOM_BAR_TOTAL_HEIGHT).width('100%');
  }
}
