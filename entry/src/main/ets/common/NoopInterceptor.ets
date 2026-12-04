import { Interceptor, Chain, HttpResponse } from 'network';

/**
 * 空操作拦截器：日志关闭（AppConfig.NETWORK_LOG_ENABLED=false）时顶替 LoggingInterceptor
 * 保持拦截器链顺序与结构一致，业务侧无需感知日志开关
 */
export class NoopInterceptor implements Interceptor {
  async intercept(chain: Chain): Promise<HttpResponse> {
    return await chain.proceed(chain.getRequest());
  }
}
