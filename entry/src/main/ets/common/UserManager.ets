import { Prefs } from './Prefs';
import { COOKIE_KEY } from './CookieInterceptor';
import { User } from '../data/user/User';
import { UserRepository, userRepo } from '../data/user/UserRepository';
import { hilog } from '@kit.PerformanceAnalysisKit';

const TAG: string = 'UserManager';

/** 用户数据持久化键（Preferences 'main_store' 内，存 User.toJson()） */
export const USER_KEY: string = 'wan_user';

/** 登录态 AppStorage 键：Mine 页 @StorageProp 订阅刷新 */
export const STORAGE_LOGGED: string = 'wanLogged';
/** 当前用户 AppStorage 键：值替换式发布（User 不可变，整体换新实例） */
export const STORAGE_USER: string = 'wanUser';

/**
 * 用户管理器（单例）：登录态的唯一事实来源
 * - logged/user 变化后 publish 到 AppStorage（'wanLogged'/'wanUser'），
 *   Mine 页 @StorageProp 订阅即时刷新——单例原始引用的属性赋值绕过 @ObjectLink 代理，
 *   无法被组件状态系统观察，改走 AppStorage 总线发布
 * - restore：启动时本地 'wan_user' 秒开，再 fetchUserInfo 验证登录态（失效则清本地）
 * - login/register：仓库调通后落本地（用户 JSON + cookie 由拦截器管）
 * - logout：服务端 cookie 置空（拦截器清）+ 本地用户数据清空
 */
export class UserManager {
  private static instance: UserManager | null = null;

  /** 登录态 */
  logged: boolean = false;
  /** 当前用户：未登录为 null */
  user: User | null = null;
  /** 仓库引用：测试可替换 */
  repo: UserRepository = userRepo;

  static getInstance(): UserManager {
    if (UserManager.instance === null) {
      UserManager.instance = new UserManager();
    }
    return UserManager.instance;
  }

  /** 启动恢复：本地 'wan_user' 存在则秒开已登录态，再请求验证刷新（失效清本地） */
  async restore(): Promise<void> {
    const raw: string = await Prefs.getString(USER_KEY, '');
    if (raw !== '') {
      const local: User | null = User.fromJson(raw);
      if (local !== null) {
        UserManager.getInstance().user = local;
        UserManager.getInstance().logged = true;
        //本地态先发布秒开，验证结果稍后再覆盖
        UserManager.publish();
      }
    }
    if (!UserManager.getInstance().logged) {
      return;
    }
    try {
      const fresh: User | null = await UserManager.getInstance().repo.fetchUserInfo();
      if (fresh === null) {
        //cookie 失效/被服务端踢出：清本地登录态
        hilog.info(0x0000, TAG, 'restore: cookie invalid, clear local user');
        await UserManager.getInstance().clearLocal();
      } else {
        UserManager.getInstance().user = fresh;
        await Prefs.putString(USER_KEY, fresh.toJson());
        UserManager.publish();
      }
    } catch (error) {
      //网络异常不清登录态：本地数据兜底展示，下次启动再验证
      hilog.warn(0x0000, TAG, 'restore: verify failed, keep local user');
    }
  }

  /** 登录：成功后用户落本地并刷新登录态 */
  async login(username: string, password: string): Promise<void> {
    const user: User = await UserManager.getInstance().repo.login(username, password);
    await UserManager.getInstance().apply(user);
  }

  /** 注册：服务端注册即下发登录 cookie，成功后同登录处理 */
  async register(username: string, password: string, repassword: string): Promise<void> {
    const user: User = await UserManager.getInstance().repo.register(username, password, repassword);
    await UserManager.getInstance().apply(user);
  }

  /** 退出登录：服务端 cookie 置空（拦截器自动清）+ 本地用户数据清空 */
  async logout(): Promise<void> {
    try {
      await UserManager.getInstance().repo.logout();
    } catch (error) {
      //服务端退出失败也继续清本地：本地登录态以客户端数据为准
      hilog.warn(0x0000, TAG, 'logout: server request failed, still clear local');
    }
    await UserManager.getInstance().clearLocal();
  }

  /** 登录态发布到 AppStorage：@StorageProp 订阅方（Mine 页）即时刷新 */
  private static publish(): void {
    const instance: UserManager = UserManager.getInstance();
    AppStorage.setOrCreate(STORAGE_LOGGED, instance.logged);
    if (instance.user !== null) {
      AppStorage.setOrCreate(STORAGE_USER, instance.user);
    } else {
      AppStorage.delete(STORAGE_USER);
    }
  }

  private async apply(user: User): Promise<void> {
    UserManager.getInstance().user = user;
    UserManager.getInstance().logged = true;
    await Prefs.putString(USER_KEY, user.toJson());
    UserManager.publish();
  }

  private async clearLocal(): Promise<void> {
    UserManager.getInstance().user = null;
    UserManager.getInstance().logged = false;
    await Prefs.remove(USER_KEY);
    await Prefs.remove(COOKIE_KEY);
    UserManager.publish();
  }
}
