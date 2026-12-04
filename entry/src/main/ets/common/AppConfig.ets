/**
 * 应用配置中心：环境/业务常量集中管理
 * - baseUrl/超时/重试参数收口在此，不散落在各客户端调用处（多环境扩展时只改这一个文件）
 * - NETWORK_LOG_ENABLED 发版前必须置 false：请求日志可能包含 cookie 等敏感头信息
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
  /** 网络请求日志开关：发版前置 false（日志可能含 cookie 等敏感头） */
  static readonly NETWORK_LOG_ENABLED: boolean = true;
}
