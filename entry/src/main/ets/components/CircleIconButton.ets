import { ThemeManager, ThemePalette } from '../common/ThemeManager';

/**
 * 玻璃圆形图标按钮：二级页顶栏返回/更多等圆形热区
 * 统一玻璃壳（半透明底 + 发丝描边）+ 图标主题染色，替换登录/注册/体系详情/Web详情四处手写副本
 */
@Component
export struct CircleIconButton {
  //图标资源（单色 SVG，经 fillColor 染色）：使用方必传，默认空串仅作编译期兜底
  icon: ResourceStr = '';
  //点击动作
  onCircleClick: () => void = () => {
  };
  //主题订阅：壳体/图标配色随深浅色切换
  @StorageProp('themeIsDark') isDark: boolean = false;

  build() {
    Stack() {
      Image(this.icon)
        .width(18)
        .height(18)
        .fillColor(this.pal().textPrimary);
    }
    .width(36)
    .height(36)
    .borderRadius(18)
    .backgroundColor(this.pal().cardBg)
    .border({ width: 0.5, color: this.pal().cardBorder })
    .onClick(() => {
      this.onCircleClick();
    });
  }

  pal(): ThemePalette {
    return this.isDark ? ThemePalette.dark() : ThemePalette.light();
  }
}
