/**
 * wanandroid 通用响应外壳：{ errorCode, errorMsg, data }
 * errorCode === 0 成功；泛型 data 承载各接口的业务数据
 * 与服务端 JSON 键一字不差（JSON.parse 直接映射，字段名不能改）
 */
export class WanResult<T> {
  errorCode: number = 0;
  errorMsg: string = '';
  data: T;

  constructor(data: T) {
    this.data = data;
  }
}
