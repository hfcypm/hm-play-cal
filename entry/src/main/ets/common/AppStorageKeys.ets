/**
 * AppStorage 总线键的唯一定义处（值不可随意改名——改键名会静默破坏发布/订阅双方）。
 * 使用方一律 import { KEY_... } 后以 @StorageProp(KEY_...) / AppStorage.setOrCreate(KEY_...) 访问，
 * 禁止裸字符串（repo_check [7/8] 白名单校验）。
 * 键值语义：
 *   themeIsDark   boolean  当前是否深色（ThemeManager 维护，发布于主题模式/系统深色变化）
 *   paletteEpoch  number   调色板发布计数（主题或节日皮肤切换时递增的响应锚点；不持久化，重启归零）
 *   wanLogged     boolean  登录态（UserManager 维护）
 *   wanUser       User|null 当前用户（UserManager 维护，值替换式发布）
 */
export const KEY_THEME_IS_DARK: string = 'themeIsDark';

export const KEY_PALETTE_EPOCH: string = 'paletteEpoch';

export const KEY_WAN_LOGGED: string = 'wanLogged';

export const KEY_WAN_USER: string = 'wanUser';
