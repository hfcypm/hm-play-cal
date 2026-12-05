import { ThemeManager, ThemePalette } from '../common/ThemeManager';

import { KEY_PALETTE_EPOCH, KEY_THEME_IS_DARK } from '../common/AppStorageKeys';
/**
 * 登录/注册表单输入框：统一高度/字号/圆角/主题底色
 * 密码框经 isPassword 开启密码类型与眼睛切换图标
 * @Link 与页面 @State 双向绑定：校验与提交仍读页面状态
 */
@Component
export struct AuthTextInput {
  //输入内容：与宿主页面 @State 双向绑定
  @Link text: string;
  //占位文案：使用方必传，默认空串仅作编译期兜底
  placeholder: ResourceStr = '';
  //是否密码输入
  isPassword: boolean = false;
  //主题订阅：文字/占位/底色随深浅色切换
  @StorageProp(KEY_THEME_IS_DARK) isDark: boolean = false;
  //主题/皮肤发布计数：ThemeManager 每次切换递增；pal() 读取作渲染依赖锚点，
  //保证切皮肤（深浅不变）时本组件也即时重着色
  @StorageProp(KEY_PALETTE_EPOCH) paletteEpoch: number = 0;

  build() {
    TextInput({ placeholder: this.placeholder, text: this.text })
      .onChange((value: string) => {
        this.text = value;
      })
      .type(this.isPassword ? InputType.Password : InputType.Normal)
      .showPasswordIcon(this.isPassword)
      .height(48)
      .fontSize(15)
      .fontColor(this.pal().textPrimary)
      .placeholderColor(this.pal().textTertiary)
      .placeholderFont({ size: 15 })
      .backgroundColor(this.inputBg())
      .borderRadius(12)
      .padding({ left: 14, right: 14 });
  }

  //输入框底色：随主题取"比卡片再沉半档"的浅/深底
  inputBg(): string {
    return this.isDark ? 'rgba(255,255,255,0.05)' : 'rgba(255,255,255,0.72)';
  }

  pal(): ThemePalette {
    //读取发布计数建立渲染依赖：主题/皮肤切换发布后（epoch+1）本组件重新取色
    const revision: number = this.paletteEpoch;
    return revision >= 0 && this.isDark ? ThemePalette.dark() : ThemePalette.light();
  }
}
