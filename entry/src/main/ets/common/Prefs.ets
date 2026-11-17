import { preferences } from '@kit.ArkData';
import { common } from '@kit.AbilityKit';
import { BusinessError } from '@kit.BasicServicesKit';
import { hilog } from '@kit.PerformanceAnalysisKit';

const TAG: string = 'Prefs';

/**
 * Preferences 轻量存储封装：全 app 唯一 'main_store' 实例
 * - EntryAbility.onCreate 调 Prefs.init(this.context) 完成初始化
 * - 各处同步取值：init 已完成直接返回，未完成 await ready 兜底
 * - 键值约定集中在各调用方常量（'wan_cookie'/'wan_user'/'theme_mode'/'app_language'）
 */
export class Prefs {
  //单例 store：init 只执行一次
  private static store: preferences.Preferences | null = null;
  //init 完成信号：并发调用方在 init 完成前 await 它兜底
  private static ready: Promise<void> = Promise.resolve();
  private static pending: boolean = false;

  /** 初始化：Ability onCreate 调用，context 传 this.context */
  static init(context: common.Context): Promise<void> {
    if (Prefs.pending || Prefs.store !== null) {
      return Prefs.ready;
    }
    Prefs.pending = true;
    Prefs.ready = preferences.getPreferences(context, 'main_store')
      .then((store: preferences.Preferences) => {
        Prefs.store = store;
        Prefs.pending = false;
        hilog.info(0x0000, TAG, 'prefs ready');
      })
      .catch((error: BusinessError) => {
        Prefs.pending = false;
        hilog.error(0x0000, TAG, `prefs init failed, code: ${error.code}, msg: ${error.message}`);
        //不抛错：初始化失败时读写走默认值降级（getString 返回 defValue），不打断启动链
      });
    return Prefs.ready;
  }

  /** 读取字符串；store 未就绪时 await ready 兜底后再读 */
  static async getString(key: string, defValue: string = ''): Promise<string> {
    await Prefs.ready;
    if (Prefs.store === null) {
      hilog.warn(0x0000, TAG, `getString("${key}") skipped: store not ready`);
      return defValue;
    }
    return Prefs.store.getSync(key, defValue) as string;
  }

  /** 写入字符串并落盘（flush 持久化） */
  static async putString(key: string, value: string): Promise<void> {
    await Prefs.ready;
    if (Prefs.store === null) {
      hilog.warn(0x0000, TAG, `putString("${key}") skipped: store not ready`);
      return;
    }
    await Prefs.store.put(key, value);
    await Prefs.store.flush();
  }

  /** 删除指定键并落盘 */
  static async remove(key: string): Promise<void> {
    await Prefs.ready;
    if (Prefs.store === null) {
      return;
    }
    await Prefs.store.delete(key);
    await Prefs.store.flush();
  }
}
