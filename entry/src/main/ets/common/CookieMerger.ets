/**
 * set-cookie 合并纯函数（无副作用、无平台依赖，可本地单元测试）：
 * 解析现有 cookie 串 → 逐条 set-cookie 行按 cookie 名覆盖/删除 → 序列化回 'name=value; name2=value2' 格式
 *
 * 规则：
 * - set-cookie 行格式 'name=value; Path=/; Domain=...'，只取第一段键值对
 * - 值为空串或 '""'（wanandroid 退出登录约定）→ 视为删除该 cookie
 * - 无键值对的畸形行（无 '=' 或以 '=' 开头）跳过；现有串中同类畸形段同样跳过
 * - 同名覆盖时保持首次插入的位置（Map 语义）
 */
export function mergeSetCookieLines(stored: string, lines: string[]): string {
  const cookieMap: Map<string, string> = new Map<string, string>();
  if (stored !== '') {
    for (const part of stored.split(';')) {
      const idx: number = part.indexOf('=');
      if (idx > 0) {
        cookieMap.set(part.substring(0, idx).trim(), part.substring(idx + 1).trim());
      }
    }
  }
  for (const line of lines) {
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
  return parts.join('; ');
}
