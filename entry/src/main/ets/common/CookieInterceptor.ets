import { Interceptor, Chain, HttpRequest, HttpResponse } from 'network';
import { Prefs } from './Prefs';
import { hilog } from '@kit.PerformanceAnalysisKit';

const TAG: string = 'CookieInterceptor';

/** cookie 持久化键（Preferences 'main_store' 内） */
export const COOKIE_KEY: string = 'wan_cookie';

/**
 * Cookie 拦截器：@ohos.http 不自动管理 cookie，wanandroid 登录态靠 cookie 维持，手动接管
 * - 请求前：从 Prefs 读 'wan_cookie' 注入 cookie 请求头（无则原样放行）
 * - 响应后：解析 rawHeaders['set-cookie']（string | Array<string>），按 cookie 名合并进本地
 *   - 登录/注册响应下发 loginUserName/token_pass 等登录 cookie → 存起来跨会话复用
 *   - logout 响应把 cookie 值置 '""' → 视为删除，自动清出本地
 * - 挂在 wanClient 拦截器链首位（先加先执行），对所有 wan 请求生效
 */
export class CookieInterceptor implements Interceptor {
  async intercept(chain: Chain): Promise<HttpResponse> {
    const request: HttpRequest = chain.getRequest();
    const stored: string = await Prefs.getString(COOKIE_KEY, '');
    let finalRequest: HttpRequest = request;
    if (stored !== '') {
      finalRequest = request.addHeader('cookie', stored);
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
        await CookieInterceptor.mergeCookies(lines);
      }
    }
    return response;
  }

  /** 合并 set-cookie 到本地：解析现有串 → 逐条按名覆盖/删除 → 回写 Prefs */
  private static async mergeCookies(lines: string[]): Promise<void> {
    const cookieMap: Map<string, string> = new Map<string, string>();
    const stored: string = await Prefs.getString(COOKIE_KEY, '');
    if (stored !== '') {
      for (const part of stored.split(';')) {
        const idx: number = part.indexOf('=');
        if (idx > 0) {
          cookieMap.set(part.substring(0, idx).trim(), part.substring(idx + 1).trim());
        }
      }
    }
    for (const line of lines) {
      //set-cookie 行格式 'name=value; Path=/; Domain=...'，只取第一段键值对
      const pair: string = line.split(';')[0].trim();
      const idx: number = pair.indexOf('=');
      if (idx <= 0) {
        continue;
      }
      const name: string = pair.substring(0, idx).trim();
      const value: string = pair.substring(idx + 1).trim();
      //logout 响应把值置空串 '""' 表示删除该 cookie
      if (value === '' || value === '""') {
        cookieMap.delete(name);
      } else {
        cookieMap.set(name, value);
      }
    }
    const parts: string[] = [];
    cookieMap.forEach((value: string, key: string) => {
      parts.push(`${key}=${value}`);
    });
    const merged: string = parts.join('; ');
    if (merged === '') {
      await Prefs.remove(COOKIE_KEY);
    } else {
      await Prefs.putString(COOKIE_KEY, merged);
    }
    hilog.debug(0x0000, TAG, `cookies merged, count: ${parts.length}`);
  }
}
