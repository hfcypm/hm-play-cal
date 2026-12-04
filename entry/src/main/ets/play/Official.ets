import { ThemeManager, ThemePalette } from '../common/ThemeManager';

/**
 * 公众号页（占位）：公众号聚合功能待接入
 * 样式与全局主题对齐（页面渐变 + 标题染色），不再是脱离主题体系的硬编码蓝底
 */
@Component
export struct Official {
  //主题订阅：页面渐变/标题配色随深浅色切换
  @StorageProp('themeIsDark') isDark: boolean = false;

  build() {
    Column() {
      Text($r('app.string.official_title'))
        .fontSize(30)
        .fontColor(this.pal().textPrimary);
    }
    .alignItems(HorizontalAlign.Center)
    .justifyContent(FlexAlign.Center)
    .layoutWeight(1)
    .width('100%')
    .height('100%')
    .backgroundColor(this.pal().bgTop)
    .linearGradient({
      angle: 180,
      colors: [[this.pal().bgTop, 0.0], [this.pal().bgMid, 0.4], [this.pal().bgBottom, 1.0]]
    });
  }

  pal(): ThemePalette {
    return this.isDark ? ThemePalette.dark() : ThemePalette.light();
  }
}
