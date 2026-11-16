import { ProjectDto } from './ProjectDto';

/**
 * 项目分页 DTO：/project/list/{page}/json?cid=xx → data 节点
 * over=true 表示当前页是最后一页
 */
export class ProjectPageDto {
  curPage: number = 0;
  over: boolean = false;
  size: number = 0;
  total: number = 0;
  datas: ProjectDto[] = [];
}
