import { hilog } from '@kit.PerformanceAnalysisKit';

const TAG: string = 'ErrorText';

/**
 * 错误展示文案统一收口：详情进日志，用户只见通用多语言文案
 * - 服务端业务 errorMsg 为中文且随接口变化，不适配 i18n；原始错误堆栈对用户不友好
 * - 列表类页面统一展示 common_load_failed（自带重试入口），细节由 hilog 留痕便于排查
 * - 登录/注册类页面保留服务端 errorMsg toast（对用户提供具体业务含义，如"密码错误"）
 */
export function errorDisplayText(error: Object): Resource {
  hilog.warn(0x0000, TAG, `request failed: ${error}`);
  return $r('app.string.common_load_failed');
}
