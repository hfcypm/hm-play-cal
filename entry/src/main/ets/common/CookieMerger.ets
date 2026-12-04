/**
 * cookie 条目：值 + 过期时间戳（毫秒）
 * expiresAt = 0 表示持久（wanandroid 登录 cookie 未下发过期属性，保持既有行为直到显式删除）；
 * expiresAt > 0 表示到期即弃（Max-Age / Expires 属性）
 */
interface CookieEntry {
  value: string;
  expiresAt: number;
}

/**
 * set-cookie 合并与请求头序列化纯函数（无副作用、无平台依赖，可本地单元测试）
 *
 * 持久化格式（Prefs 'wan_cookie'）：JSON 记录 {"name":{"value":"...","expiresAt":毫秒}}；
 * 兼容迁移：读到非 JSON 的旧版明文 'name=value; name2=value2' 时自动按旧格式解析（视为持久）
 *
 * 合并规则：
 * - set-cookie 行格式 'name=value; Path=/; Domain=...; Max-Age=...; Expires=...'，
 *   第一段为键值对，其余段为属性（Max-Age 秒 / Expires RFC 时间，属性名大小写不敏感）
 * - 值为空串或 '""'（wanandroid 退出登录约定）→ 删除该 cookie
 * - Max-Age<=0 或 Expires 已过期 → 视为删除；无过期属性 → 持久
 * - 无键值对的畸形行跳过；同名覆盖保持首次插入位置（Map 语义）
 *
 * 现在时间由调用方注入（nowMs），测试可确定性验证过期行为
 */

/** 合并 set-cookie 行到持久化记录：返回合并后的 JSON 串；无任何存活 cookie 时返回 ''（调用方应删除持久化键） */
export function mergeSetCookieLines(stored: string, lines: string[], nowMs: number): string {
  const map: Map<string, CookieEntry> = parseStoredMap(stored, nowMs);
  for (const line of lines) {
    const segments: string[] = line.split(';');
    const pair: string = segments[0].trim();
    const idx: number = pair.indexOf('=');
    if (idx <= 0) {
      continue;
    }
    const name: string = pair.substring(0, idx).trim();
    const value: string = pair.substring(idx + 1).trim();
    //logout 响应把值置空串 '""' 表示删除该 cookie
    if (value === '' || value === '""') {
      map.delete(name);
      continue;
    }
    //默认持久，随后被 Max-Age / Expires 属性覆盖（后出现的属性生效）
    let expiresAt: number = 0;
    for (let i = 1; i < segments.length; i++) {
      const attr: string = segments[i].trim();
      const attrIdx: number = attr.indexOf('=');
      if (attrIdx <= 0) {
        continue;
      }
      const attrName: string = attr.substring(0, attrIdx).trim().toLowerCase();
      const attrValue: string = attr.substring(attrIdx + 1).trim();
      if (attrName === 'max-age') {
        const seconds: number = Number(attrValue);
        if (!isNaN(seconds)) {
          expiresAt = nowMs + seconds * 1000;
        }
      } else if (attrName === 'expires') {
        const time: number = Date.parse(attrValue);
        if (!isNaN(time)) {
          expiresAt = time;
        }
      }
    }
    if (expiresAt > 0 && expiresAt <= nowMs) {
      //即时过期（Max-Age=0 / 已过期的 Expires）：视为删除
      map.delete(name);
    } else {
      map.set(name, { value: value, expiresAt: expiresAt });
    }
  }
  return stringifyMap(map, nowMs);
}

/** 读取侧序列化：持久化记录 → 请求头 'name=value; name2=value2'（过期条目过滤，空则返回 ''） */
export function cookieHeaderFromStored(stored: string, nowMs: number): string {
  const map: Map<string, CookieEntry> = parseStoredMap(stored, nowMs);
  const parts: string[] = [];
  map.forEach((entry: CookieEntry, name: string) => {
    parts.push(`${name}=${entry.value}`);
  });
  return parts.join('; ');
}

/** 解析持久化记录：新格式 JSON 优先，解析失败/非对象回落旧版明文格式（迁移兼容）；顺带过滤已过期条目 */
function parseStoredMap(stored: string, nowMs: number): Map<string, CookieEntry> {
  const map: Map<string, CookieEntry> = new Map<string, CookieEntry>();
  if (stored === '') {
    return map;
  }
  //新格式：{"name":{"value":..,"expiresAt":..}}
  try {
    const parsed: Object = JSON.parse(stored) as Object;
    if (parsed !== null && typeof parsed === 'object' && !Array.isArray(parsed)) {
      const record: Record<string, Object> = parsed as Record<string, Object>;
      const keys: string[] = Object.keys(record);
      let loaded: number = 0;
      for (const key of keys) {
        const entry: Object = record[key];
        if (entry !== null && typeof entry === 'object') {
          const typed: CookieEntry = entry as CookieEntry;
          if (typeof typed.value === 'string' && typeof typed.expiresAt === 'number') {
            if (typed.expiresAt <= 0 || typed.expiresAt > nowMs) {
              map.set(key, { value: typed.value, expiresAt: typed.expiresAt });
              loaded++;
            }
          }
        }
      }
      if (loaded > 0) {
        return map;
      }
      //合法 JSON 但无存活条目：直接返回（不回落到旧格式误解析）
      return map;
    }
  } catch (error) {
    //非合法 JSON：按旧版明文格式继续处理
  }
  //旧版明文格式 'name=value; name2=value2'（视为持久，expiresAt=0）
  for (const part of stored.split(';')) {
    const idx: number = part.indexOf('=');
    if (idx > 0) {
      map.set(part.substring(0, idx).trim(), { value: part.substring(idx + 1).trim(), expiresAt: 0 });
    }
  }
  return map;
}

/** 序列化存活条目为 JSON 记录；过期条目（expiresAt>0 且已到期）不落盘；无存活条目返回 '' */
function stringifyMap(map: Map<string, CookieEntry>, nowMs: number): string {
  const record: Record<string, CookieEntry> = {};
  let alive: number = 0;
  map.forEach((entry: CookieEntry, name: string) => {
    if (entry.expiresAt > 0 && entry.expiresAt <= nowMs) {
      return;
    }
    record[name] = { value: entry.value, expiresAt: entry.expiresAt };
    alive++;
  });
  if (alive === 0) {
    return '';
  }
  return JSON.stringify(record);
}
