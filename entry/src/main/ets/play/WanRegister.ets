import { setStatusBar } from '../common/StatusBarUtil';
import { ThemeManager, ThemePalette } from '../common/ThemeManager';
import { UserManager } from '../common/UserManager';
import { CircleIconButton } from '../components/CircleIconButton';
import { AuthTextInput } from '../components/AuthTextInput';
import { BusinessError } from '@kit.BasicServicesKit';

import { KEY_PALETTE_EPOCH, KEY_THEME_IS_DARK } from '../common/AppStorageKeys';
/**
 * 注册页（NavDestination，router_map 注册为 WanRegister）：
 * - 布局同登录页：顶栏返回（公共组件）+ 玻璃卡片表单（AuthTextInput 公共组件）
 * - 表单：用户名/密码/确认密码 + 注册按钮
 * - 客户端校验：用户名 ≥3 字符、密码 ≥6 位、两次密码一致
 * - 注册成功 → 服务端同时下发登录 cookie（注册即登录），toast 后 pop 回登录页；
 *   登录页 onShown 检测到已登录会再自动 pop 回 Mine（用户卡已由 UserManager 刷新）
 */
@Builder
export function WanRegisterPageBuilder() {
  WanRegister();
}

@Component
struct WanRegister {
  @State username: string = '';
  @State password: string = '';
  @State repassword: string = '';
  @State submitting: boolean = false;
  @StorageProp(KEY_THEME_IS_DARK) isDark: boolean = false;
  //主题/皮肤发布计数：ThemeManager 每次切换递增；pal() 读取作渲染依赖锚点，
  //保证切皮肤（深浅不变）时本组件也即时重着色
  @StorageProp(KEY_PALETTE_EPOCH) paletteEpoch: number = 0;
  navPathStack: NavPathStack = new NavPathStack();

  aboutToAppear(): void {
    setStatusBar(this.getUIContext(), this.pal().statusBarBg, this.pal().statusBarContent);
  }

  build() {
    NavDestination() {
      Column() {
        //顶栏：玻璃圆钮返回 + 标题
        Row() {
          CircleIconButton({
            icon: $r('app.media.ic_back'),
            onCircleClick: () => {
              this.navPathStack.pop();
            }
          });

          Text($r('app.string.register_title'))
            .fontSize(18)
            .fontWeight(FontWeight.Medium)
            .fontColor(this.pal().textPrimary)
            .margin({ left: 12 });
        }
        .width('100%')
        .padding({ left: 16, right: 16, top: 8 })
        .height(56);

        //表单卡片：三个输入框 + 注册按钮
        Column({ space: 14 }) {
          AuthTextInput({
            text: $username,
            placeholder: $r('app.string.login_username_hint'),
            isPassword: false
          });

          AuthTextInput({
            text: $password,
            placeholder: $r('app.string.login_password_hint'),
            isPassword: true
          });

          AuthTextInput({
            text: $repassword,
            placeholder: $r('app.string.register_confirm_hint'),
            isPassword: true
          });

          Button($r('app.string.register_submit'))
            .width('100%')
            .height(46)
            .fontSize(16)
            .fontWeight(FontWeight.Medium)
            .fontColor(Color.White)
            .backgroundColor(this.pal().accent)
            .borderRadius(23)
            .opacity(this.submitting ? 0.6 : 1.0)
            .enabled(!this.submitting)
            .onClick(() => {
              this.doRegister();
            });
        }
        .alignItems(HorizontalAlign.Start)
        .width('100%')
        .padding(18)
        .borderRadius(20)
        .backgroundColor(this.pal().cardBg)
        .border({ width: 0.5, color: this.pal().cardBorder })
        .shadow({ radius: 16, color: this.pal().cardShadow, offsetY: 6 })
        .margin({ left: 20, right: 20, top: 28 });

        //回登录链接
        Text($r('app.string.register_to_login'))
          .fontSize(14)
          .fontColor(this.pal().textSecondary)
          .margin({ top: 20 })
          .padding(8)
          .onClick(() => {
            this.navPathStack.pop();
          });
      }
      .alignItems(HorizontalAlign.Center)
      .width('100%')
      .height('100%');
    }
    .hideTitleBar(true)
    .backgroundColor(this.pal().bgTop)
    .linearGradient({
      angle: 180,
      colors: [[this.pal().bgTop, 0.0], [this.pal().bgMid, 0.4], [this.pal().bgBottom, 1.0]]
    })
    .onReady((ctx: NavDestinationContext) => {
      this.navPathStack = ctx.pathStack;
    });
  }

  async doRegister(): Promise<void> {
    const name: string = this.username.trim();
    if (name.length < 3) {
      this.toast($r('app.string.error_username_short'));
      return;
    }
    if (this.password.length < 6) {
      this.toast($r('app.string.error_password_short'));
      return;
    }
    if (this.repassword !== this.password) {
      this.toast($r('app.string.error_password_mismatch'));
      return;
    }
    this.submitting = true;
    try {
      //注册即登录：服务端同时下发登录 cookie
      await UserManager.getInstance().register(name, this.password, this.repassword);
      this.toast($r('app.string.register_success'));
      //pop 回登录页，登录页 onShown 检测到已登录会再自动 pop 回 Mine
      this.navPathStack.pop();
    } catch (error) {
      const err: BusinessError = error as BusinessError;
      this.toast(err.message);
    } finally {
      this.submitting = false;
    }
  }

  pal(): ThemePalette {
    //读取发布计数建立渲染依赖：主题/皮肤切换发布后（epoch+1）本组件重新取色
    const revision: number = this.paletteEpoch;
    return revision >= 0 && this.isDark ? ThemePalette.dark() : ThemePalette.light();
  }

  toast(message: ResourceStr): void {
    this.getUIContext().getPromptAction().showToast({ message: message });
  }
}
