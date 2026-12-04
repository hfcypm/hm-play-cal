import { bundleManager } from '@kit.AbilityKit';
import { hilog } from '@kit.PerformanceAnalysisKit';

const TAG: string = 'AppConfig';

/**
 * 应用配置中心：环境/业务常量集中管理
 * - baseUrl/超时/重试参数收口在此，不散落在各客户端调用处（多环境扩展时只改这一个文件）
 * - NETWORK_LOG_ENABLED 由当前运行包的签名类型自动判定：
 *   debug 签名 → 开；release/distribution 签名（上架产物）→ 关。
 *   请求日志可能包含 cookie 等敏感头信息，发布产物天然不带请求日志，
 *   杜绝"发版前忘记手动关"。检测为系统服务同步调用（不依赖 UI 上下文），
 *   在类加载期完成，早于拦截器链装配读取，无异步竞态
 */
export class AppConfig {
  /** wanandroid API 基础地址 */
  static readonly WAN_BASE_URL: string = 'https://www.wanandroid.com';
  /** 连接超时（毫秒） */
  static readonly CONNECT_TIMEOUT_MS: number = 10000;
  /** 读取超时（毫秒） */
  static readonly READ_TIMEOUT_MS: number = 15000;
  /** GET 失败重试次数 */
  static readonly RETRY_COUNT: number = 2;
  /** 重试间隔（毫秒） */
  static readonly RETRY_INTERVAL_MS: number = 500;
  /** 网络请求日志开关：类加载期按包签名类型自动判定（debug=开 / release·distribution=关） */
  static readonly NETWORK_LOG_ENABLED: boolean = AppConfig.detectDebugPackage();

  /**
   * 同步检测当前包是否为非发布签名：
   * appProvisionType 取值 'debug'/'release'/'distribution'（调试/发布/应用市场分发签名），
   * 仅显式 release/distribution 关日志——未知取值（未签名运行等开发场景）保守保持开，不影响调试；
   * 检测异常回落为开并留警告日志（发布签名包必能正确识别并关闭）
   */
  private static detectDebugPackage(): boolean {
    try {
      const flags: bundleManager.BundleFlag = bundleManager.BundleFlag.GET_BUNDLE_INFO_WITH_APPLICATION;
      const bundleInfo: bundleManager.BundleInfo = bundleManager.getBundleInfoForSelfSync(flags);
      const appInfo: bundleManager.ApplicationInfo = bundleInfo.appInfo;
      return appInfo.appProvisionType !== 'release' && appInfo.appProvisionType !== 'distribution';
    } catch (error) {
      hilog.warn(0x0000, TAG, `detect provision type failed, network log stays on: ${error}`);
      return true;
    }
  }
}
