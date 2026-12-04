import { HttpClient, LoggingInterceptor, RetryInterceptor } from 'network';
import { CookieInterceptor } from './CookieInterceptor';
import { NoopInterceptor } from './NoopInterceptor';
import { AppConfig } from './AppConfig';

/**
 * wanandroid 客户端：baseUrl/超时/重试等配置统一收口 AppConfig
 * CookieInterceptor 挂链首位（先加先执行）：请求前注入登录 cookie、响应后合并 set-cookie
 * LoggingInterceptor 受 AppConfig.NETWORK_LOG_ENABLED 控制（关闭时用 NoopInterceptor
 * 占位保持链结构一致）：开关由包签名类型自动判定（debug 开 / release·distribution 关），
 * 日志可能含 cookie 敏感头，发布产物天然不带
 */
export const wanClient: HttpClient = HttpClient.builder()
  .setBaseUrl(AppConfig.WAN_BASE_URL)
  .setConnectTimeout(AppConfig.CONNECT_TIMEOUT_MS)
  .setReadTimeout(AppConfig.READ_TIMEOUT_MS)
  .addInterceptor(new CookieInterceptor())
  .addInterceptor(AppConfig.NETWORK_LOG_ENABLED ? new LoggingInterceptor() : new NoopInterceptor())
  .addInterceptor(new RetryInterceptor(AppConfig.RETRY_COUNT, AppConfig.RETRY_INTERVAL_MS))
  .build();
