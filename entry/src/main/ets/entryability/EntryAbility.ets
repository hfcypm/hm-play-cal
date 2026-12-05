import { AbilityConstant, ConfigurationConstant, UIAbility, Want } from '@kit.AbilityKit';
import { hilog } from '@kit.PerformanceAnalysisKit';
import { window } from '@kit.ArkUI';
import { BusinessError } from '@kit.BasicServicesKit';
import { Prefs } from '../common/Prefs';
import { ThemeManager } from '../common/ThemeManager';
import { UserManager } from '../common/UserManager';

const DOMAIN = 0x0000;
const TAG = 'EntryAbility';

export default class EntryAbility extends UIAbility {
  onCreate(want: Want, launchParam: AbilityConstant.LaunchParam): void {
    hilog.info(DOMAIN, TAG, '%{public}s', 'Ability onCreate');
    //同步预装载：onCreate 先于 onWindowStageCreate 完成；先把 rawfile 调色板装进内存并发布一次——
    //杜绝首帧按内置浅色兜底渲染（异步链读回模式/皮肤后再重算发布，幂等）
    ThemeManager.initSync(this.context);
    //启动初始化链：Preferences 就绪 → 主题初始化（装载 rawfile/theme_palette.json 调色板 + 恢复模式发布 isDark）→ 用户登录态恢复（cookie 验证）
    Prefs.init(this.context)
      .then(() => ThemeManager.init(this.context))
      .then(() => UserManager.getInstance().restore())
      .catch((error: BusinessError) => {
        hilog.error(DOMAIN, TAG, 'Startup init failed, code: %{public}d, msg: %{public}s',
          error.code, error.message);
      });
  }

  onDestroy(): void {
    hilog.info(DOMAIN, TAG, '%{public}s', 'Ability onDestroy');
  }

  onWindowStageCreate(windowStage: window.WindowStage): void {
    // Main window is created, set main page for this ability
    hilog.info(DOMAIN, TAG, '%{public}s', 'Ability onWindowStageCreate');

    windowStage.loadContent('pages/PlayHM', (err) => {
      if (err.code) {
        hilog.error(DOMAIN, TAG, 'Failed to load the content. Cause: %{public}s', JSON.stringify(err));
        return;
      }
      hilog.info(DOMAIN, TAG, 'Succeeded in loading the content.');
    });

    try {
      this.context.getApplicationContext().setColorMode(ConfigurationConstant.ColorMode.COLOR_MODE_NOT_SET);
    } catch (err) {
      hilog.error(DOMAIN, TAG, 'Failed to set colorMode. Cause: %{public}s', JSON.stringify(err));
    }
  }

  onWindowStageDestroy(): void {
    // Main window is destroyed, release UI related resources
    hilog.info(DOMAIN, TAG, '%{public}s', 'Ability onWindowStageDestroy');
  }

  onForeground(): void {
    // Ability has brought to foreground
    hilog.info(DOMAIN, TAG, '%{public}s', 'Ability onForeground');
  }

  onBackground(): void {
    // Ability has back to background
    hilog.info(DOMAIN, TAG, '%{public}s', 'Ability onBackground');
  }
};