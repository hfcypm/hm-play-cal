import { HttpClient, LoggingInterceptor, RetryInterceptor, HeaderInterceptor } from 'network';

/**
 * 应用级客户端：框架（network 模块）只提供能力，业务配置权在这边
 * baseUrl/超时/拦截器按业务定制，全 app 复用这一个实例
 */
export const apiClient: HttpClient = HttpClient.builder()
  .setBaseUrl('https://httpbin.org')
  .setConnectTimeout(10000)
  .setReadTimeout(15000)
  .addInterceptor(new HeaderInterceptor({ 'x-platform': 'HarmonyOS' }))
  .addInterceptor(new LoggingInterceptor())
  .addInterceptor(new RetryInterceptor(2, 500))
  .build();
