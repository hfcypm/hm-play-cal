/**
 * 体系分类 DTO：/tree/json 数组元素（递归结构：children 为二级目录，字段同构）
 * 只挑 UI 用到的字段，字段名与 JSON 键一字不差
 */
export class TreeDto {
  id: number = 0;
  name: string = '';
  children: TreeDto[] = [];
}
