import { setStatusBar } from '../common/StatusBarUtil';
import { ThemeManager, ThemePalette } from '../common/ThemeManager';
import { UserManager } from '../common/UserManager';
import { BusinessError } from '@kit.BasicServicesKit';

/**
 * 登录页（NavDestination，router_map 注册为 WanLogin）：
 * - 顶栏：玻璃圆钮返回 + 标题
 * - 玻璃卡片表单：用户名/密码（InputType.Password 自带眼睛切换）+ 登录按钮
 * - 客户端校验：用户名 ≥3 字符、密码 ≥6 位，不合法 toast 提示
 * - 登录成功 → toast + pop 回 Mine（Mine 订阅 UserManager 自动刷新用户卡）
 * - onShown 自动退栈：从注册页返回时若已登录（注册即登录），自动 pop 回 Mine
 */
@Builder
export function WanLoginPageBuilder() {
  WanLogin();
}

@Component
struct WanLogin {
  @State username: string = '';
  @State password: string = '';
  @State submitting: boolean = false;
  @StorageProp('themeIsDark') isDark: boolean = false;
  navPathStack: NavPathStack = new NavPathStack();

  aboutToAppear(): void {
    setStatusBar(this.getUIContext(), this.pal().statusBarBg, this.pal().statusBarContent);
  }

  build() {
    NavDestination() {
      Column() {
        //顶栏：玻璃圆钮返回 + 标题
        Row() {
          Stack() {
            Image($r('app.media.ic_back'))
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
            this.navPathStack.pop();
          });

          Text($r('app.string.login_title'))
            .fontSize(18)
            .fontWeight(FontWeight.Medium)
            .fontColor(this.pal().textPrimary)
            .margin({ left: 12 });
        }
        .width('100%')
        .padding({ left: 16, right: 16, top: 8 })
        .height(56);

        //表单卡片：玻璃底 + 两个输入框 + 登录按钮
        Column({ space: 14 }) {
          TextInput({ placeholder: $r('app.string.login_username_hint'), text: this.username })
            .onChange((value: string) => {
              this.username = value;
            })
            .height(48)
            .fontSize(15)
            .fontColor(this.pal().textPrimary)
            .placeholderColor(this.pal().textTertiary)
            .placeholderFont({ size: 15 })
            .backgroundColor(this.inputBg())
            .borderRadius(12)
            .padding({ left: 14, right: 14 });

          TextInput({ placeholder: $r('app.string.login_password_hint'), text: this.password })
            .onChange((value: string) => {
              this.password = value;
            })
            .type(InputType.Password)
            .showPasswordIcon(true)
            .height(48)
            .fontSize(15)
            .fontColor(this.pal().textPrimary)
            .placeholderColor(this.pal().textTertiary)
            .placeholderFont({ size: 15 })
            .backgroundColor(this.inputBg())
            .borderRadius(12)
            .padding({ left: 14, right: 14 });

          Button($r('app.string.login_submit'))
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
              this.doLogin();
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

        //去注册链接
        Text($r('app.string.login_to_register'))
          .fontSize(14)
          .fontColor(this.pal().textSecondary)
          .margin({ top: 20 })
          .padding(8)
          .onClick(() => {
            this.navPathStack.pushPath({ name: 'WanRegister' });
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
    })
    //从注册页返回时若已登录（注册即登录），自动退栈回 Mine
    .onShown(() => {
      if (UserManager.getInstance().logged) {
        this.navPathStack.pop();
      }
    });
  }

  async doLogin(): Promise<void> {
    const name: string = this.username.trim();
    if (name.length < 3) {
      this.toast($r('app.string.error_username_short'));
      return;
    }
    if (this.password.length < 6) {
      this.toast($r('app.string.error_password_short'));
      return;
    }
    this.submitting = true;
    try {
      await UserManager.getInstance().login(name, this.password);
      this.toast($r('app.string.login_success'));
      this.navPathStack.pop();
    } catch (error) {
      const err: BusinessError = error as BusinessError;
      this.toast(err.message);
    } finally {
      this.submitting = false;
    }
  }

  //输入框底色：随主题取"比卡片再沉半档"的浅/深底
  inputBg(): string {
    return this.isDark ? 'rgba(255,255,255,0.05)' : 'rgba(255,255,255,0.72)';
  }

  pal(): ThemePalette {
    return this.isDark ? ThemePalette.dark() : ThemePalette.light();
  }

  toast(message: ResourceStr): void {
    this.getUIContext().getPromptAction().showToast({ message: message });
  }
}
