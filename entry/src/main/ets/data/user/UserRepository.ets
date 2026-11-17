import { HttpError, HttpErrorKind } from 'network';
import { wanClient } from '../../common/ApiClient';
import { WanResult } from '../WanResult';
import { UserDto } from './UserDto';
import { UserInfoPageDto } from './UserInfoPageDto';
import { User } from './User';

/** 未登录错误码：wanandroid 约定 -1001 = 请先登录 */
export const WAN_ERROR_NOT_LOGIN: number = -1001;

/**
 * 用户数据仓库：登录/注册/用户信息/退出
 * - 登录/注册必须表单提交（JSON body 服务端解析不出参数），成功后 fetchUserInfo 拉全量信息
 * - fetchUserInfo 对 -1001 返回 null（未登录），其余业务失败抛 HttpError
 * - logout 的 Set-Cookie 置空由 CookieInterceptor 自动清理本地 cookie
 */
export class UserRepository {
  /**
   * 登录：表单 POST username/password → 成功后拉取用户信息返回 User
   * 业务失败（密码错误等）抛 HttpError，message 为服务端 errorMsg（中文）
   */
  async login(username: string, password: string): Promise<User> {
    const result: WanResult<UserDto> = await wanClient.postFormForObject<WanResult<UserDto>>(
      '/user/login', { 'username': username, 'password': password });
    if (result.errorCode !== 0) {
      throw new HttpError(HttpErrorKind.UNKNOWN, result.errorCode, result.errorMsg);
    }
    return this.requireUser();
  }

  /**
   * 注册：表单 POST username/password/repassword → 服务端同时下发登录 cookie（注册即登录）
   * 重复注册等业务失败抛 HttpError，message 为服务端 errorMsg
   */
  async register(username: string, password: string, repassword: string): Promise<User> {
    const result: WanResult<UserDto> = await wanClient.postFormForObject<WanResult<UserDto>>(
      '/user/register', { 'username': username, 'password': password, 'repassword': repassword });
    if (result.errorCode !== 0) {
      throw new HttpError(HttpErrorKind.UNKNOWN, result.errorCode, result.errorMsg);
    }
    return this.requireUser();
  }

  /**
   * 拉取当前登录用户信息：-1001（未登录/登录失效）返回 null，其余业务失败抛 HttpError
   */
  async fetchUserInfo(): Promise<User | null> {
    const result: WanResult<UserInfoPageDto> =
      await wanClient.getForObject<WanResult<UserInfoPageDto>>('/user/lg/userinfo/json');
    if (result.errorCode === WAN_ERROR_NOT_LOGIN) {
      return null;
    }
    if (result.errorCode !== 0) {
      throw new HttpError(HttpErrorKind.UNKNOWN, result.errorCode, result.errorMsg);
    }
    if (result.data === null || result.data === undefined || result.data.userInfo === null) {
      throw new HttpError(HttpErrorKind.PARSE, -1, '用户信息数据为空');
    }
    return User.fromInfo(result.data);
  }

  /** 退出登录：服务端 Set-Cookie 全部置空，本地 cookie 由拦截器自动清理 */
  async logout(): Promise<void> {
    await wanClient.get('/user/logout/json');
  }

  //登录/注册成功后的收尾：立刻拉取用户信息（校验登录态已生效）
  private async requireUser(): Promise<User> {
    const user: User | null = await this.fetchUserInfo();
    if (user === null) {
      throw new HttpError(HttpErrorKind.UNKNOWN, -1, '登录态未生效');
    }
    return user;
  }
}

export const userRepo = new UserRepository();
