/**
 * 项目分类 DTO：/project/tree/json → data 数组元素
 * 只挑 UI 用到的字段，字段名与 JSON 键一字不差
 */
export class ProjectTabDto {
  id: number = 0;
  name: string = '';
}
