import { window } from '@kit.ArkUI';
import { common } from '@kit.AbilityKit';
import { BusinessError } from '@kit.BasicServicesKit';
import { hilog } from '@kit.PerformanceAnalysisKit';

const TAG: string = 'StatusBarUtil';

/**
 * 页面级自定义状态栏底色
 * 用法：@Entry 页面在 aboutToAppear 调用；NavDestination 页面在 .onShown 设置、.onHidden 恢复上一页样式
 * @param context 组件上下文，传 getContext(this)
 * @param bgColor 状态栏底色，十六进制字符串，如 '#FFFFFF'
 * @param contentColor 状态栏内容色（时间/电量图标），深色底配 '#FFFFFF'，浅色底配 '#000000'
 */
export function setStatusBar(context: common.Context, bgColor: string, contentColor: string = '#FFFFFF'): void {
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
