import { Interceptor, Chain, HttpRequest, HttpResponse } from 'network';
import { Prefs } from './Prefs';
import { mergeSetCookieLines, cookieHeaderFromStored } from './CookieMerger';
import { hilog } from '@kit.PerformanceAnalysisKit';

const TAG: string = 'CookieInterceptor';

/** cookie 持久化键（Preferences 'main_store' 内，值为 JSON 记录 {name:{value,expiresAt}}，含过期时间） */
export const COOKIE_KEY: string = 'wan_cookie';

/**
 * Cookie 拦截器：@ohos.http 不自动管理 cookie，wanandroid 登录态靠 cookie 维持，手动接管
 * - 请求前：从 Prefs 读 'wan_cookie'（JSON 记录，兼容旧版明文自动迁移），过滤已过期条目后
 *   序列化注入 cookie 请求头（无存活 cookie 则原样放行）
 * - 响应后：解析 rawHeaders['set-cookie']（string | Array<string>），合并进本地
 *   - 登录/注册响应下发 loginUserName/token_pass 等登录 cookie → 存起来跨会话复用
 *   - logout 响应把 cookie 值置 '""' / Max-Age=0 / 过期 Expires → 视为删除，自动清出本地
 *   - 带 Max-Age/Expires 属性的 cookie 到期自动失效（合并与读取两侧都过滤）
 *   - 合并/序列化规则收口在纯函数 mergeSetCookieLines / cookieHeaderFromStored（可单测）
 * - 合并经串行队列执行：并发响应的 set-cookie 按到达顺序排队做"读-改-写"，
 *   避免并发丢失更新（后写覆盖先写导致某个 cookie 被吞）
 * - 挂在 wanClient 拦截器链首位（先加先执行），对所有 wan 请求生效
 */
export class CookieInterceptor implements Interceptor {
  /** cookie 合并串行队列：上一笔合并完成前，下一笔排队等待 */
  private static mergeQueue: Promise<void> = Promise.resolve();

  async intercept(chain: Chain): Promise<HttpResponse> {
    const request: HttpRequest = chain.getRequest();
    const stored: string = await Prefs.getString(COOKIE_KEY, '');
    let finalRequest: HttpRequest = request;
    //读取侧：过滤过期条目，序列化为请求头
    const header: string = cookieHeaderFromStored(stored, Date.now());
    if (header !== '') {
      finalRequest = request.addHeader('cookie', header);
    }
    const response: HttpResponse = await chain.proceed(finalRequest);
    const rawHeaders: Record<string, Object> = response.rawHeaders as Record<string, Object>;
    const setCookie: Object | undefined = rawHeaders['set-cookie'];
    if (setCookie !== undefined && setCookie !== null) {
      const lines: string[] = [];
      if (typeof setCookie === 'string') {
        lines.push(setCookie);
      } else if (Array.isArray(setCookie)) {
        const array: Object[] = setCookie as Object[];
        for (const line of array) {
          if (typeof line === 'string') {
            lines.push(line);
          }
        }
      }
      if (lines.length > 0) {
        await CookieInterceptor.mergeSerialized(lines);
      }
    }
    return response;
  }

  /** 合并入串行队列：队列内重新读 Prefs（保证基于最新库存合并）→ 纯函数合并 → 回写 */
  private static async mergeSerialized(lines: string[]): Promise<void> {
    const task: Promise<void> = CookieInterceptor.mergeQueue
      .then(async (): Promise<void> => {
        const stored: string = await Prefs.getString(COOKIE_KEY, '');
        const merged: string = mergeSetCookieLines(stored, lines, Date.now());
        if (merged === '') {
          await Prefs.remove(COOKIE_KEY);
        } else {
          await Prefs.putString(COOKIE_KEY, merged);
        }
        hilog.debug(0x0000, TAG, 'cookies merged');
      })
      .catch(() => {
        //合并失败不阻断请求链：cookie 下次响应还会重合并，登录态可由重新登录恢复
        hilog.warn(0x0000, TAG, 'merge cookies failed');
      });
    CookieInterceptor.mergeQueue = task;
    await task;
  }
}
