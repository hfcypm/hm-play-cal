import { window, UIContext } from '@kit.ArkUI';
import { common } from '@kit.AbilityKit';
import { BusinessError } from '@kit.BasicServicesKit';
import { hilog } from '@kit.PerformanceAnalysisKit';

const TAG: string = 'StatusBarUtil';

/**
 * 页面级自定义状态栏底色
 * 用法：@Entry 页面在 aboutToAppear 调用；NavDestination 页面在 .onShown 设置、.onHidden 恢复上一页样式
 * @param uiContext 组件 UI 上下文，传 this.getUIContext()（旧的 getContext(this) 已废弃，改用 UIContext#getHostContext）
 * @param bgColor 状态栏底色，十六进制字符串，如 '#FFFFFF'
 * @param contentColor 状态栏内容色（时间/电量图标），深色底配 '#FFFFFF'，浅色底配 '#000000'
 */
export function setStatusBar(uiContext: UIContext, bgColor: string, contentColor: string = '#FFFFFF'): void {
  const context: common.Context | undefined = uiContext.getHostContext();
  if (!context) {
    hilog.warn(0x0000, TAG, 'setStatusBar skipped: no host context');
    return;
  }
  window.getLastWindow(context)
    .then((win: window.Window) => {
      win.setWindowSystemBarProperties({
        statusBarColor: bgColor,
        statusBarContentColor: contentColor
      });
    })
    .catch((error: BusinessError) => {
      hilog.error(0x0000, TAG, `setStatusBar failed, code: ${error.code}, msg: ${error.message}`);
    });
}
