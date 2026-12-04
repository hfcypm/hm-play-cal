//BuildProfile.ets 由 hvigor 在每次构建时自动生成于模块根目录（entry/BuildProfile.ets，已 gitignore），
//BUILD_MODE_NAME 反映本次构建模式（debug/release），无需手工维护开关
import BuildProfile from '../../../../BuildProfile';

/**
 * 应用配置中心：环境/业务常量集中管理
 * - baseUrl/超时/重试参数收口在此，不散落在各客户端调用处（多环境扩展时只改这一个文件）
 * - NETWORK_LOG_ENABLED 自动跟随构建模式：debug 开、release 关——
 *   请求日志可能包含 cookie 等敏感头信息，发布产物天然不带请求日志，杜绝"发版前忘记手动关"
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
  /** 网络请求日志开关：跟随构建模式自动启停（debug=开 / release=关） */
  static readonly NETWORK_LOG_ENABLED: boolean = BuildProfile.BUILD_MODE_NAME === 'debug';
}
