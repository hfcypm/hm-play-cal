import { HttpError, HttpErrorKind } from 'network';
import { wanClient } from '../../common/ApiClient';
import { WanResult } from '../WanResult';
import { ProjectTabDto } from './ProjectTabDto';
import { ProjectDto } from './ProjectDto';
import { ProjectPageDto } from './ProjectPageDto';
import { ProjectTab } from './ProjectTab';
import { ProjectItem } from './ProjectItem';

/**
 * 分页大小：接口支持 page_size ∈ [1-40]，不传用默认值；一旦传入，后续分页必须恒带同值
 * 全链路恒传 30：首屏 30 条、上拉每次 30 条，页码与请求一一对应，无需缓冲器
 */
export const PROJECT_PAGE_SIZE: number = 30;

/**
 * 单页查询结果：items 已转 UI 模型，over 表示是否最后一页
 */
export class ProjectPage {
  items: ProjectItem[];
  over: boolean;

  constructor(items: ProjectItem[], over: boolean) {
    this.items = items;
    this.over = over;
  }
}

/**
 * 项目数据仓库：分类树 + 分类下项目分页，DTO→UI 模型转换唯一发生地
 * 无状态（页码游标归 ViewModel）：tab 切换频繁换 cid，仓库不携带任何 cid 相关状态
 */
export class ProjectRepository {
  async getTabs(): Promise<ProjectTab[]> {
    const result: WanResult<ProjectTabDto[]> =
      await wanClient.getForObject<WanResult<ProjectTabDto[]>>('/project/tree/json');
    //wanandroid 约定 errorCode === 0 成功，业务失败统一转 HttpError 抛出
    if (result.errorCode !== 0) {
      throw new HttpError(HttpErrorKind.UNKNOWN, result.errorCode, result.errorMsg);
    }
    if (result.data === null || result.data === undefined) {
      throw new HttpError(HttpErrorKind.PARSE, -1, '项目分类数据为空');
    }
    const tabs: ProjectTab[] = [];
    for (const dto of result.data) {
      tabs.push(new ProjectTab(dto.id, dto.name));
    }
    return tabs;
  }

  async getProjects(cid: number, page: number): Promise<ProjectPage> {
    const result: WanResult<ProjectPageDto> =
      await wanClient.getForObject<WanResult<ProjectPageDto>>(
        `/project/list/${page}/json?cid=${cid}&page_size=${PROJECT_PAGE_SIZE}`);
    if (result.errorCode !== 0) {
      throw new HttpError(HttpErrorKind.UNKNOWN, result.errorCode, result.errorMsg);
    }
    if (result.data === null || result.data === undefined ||
      result.data.datas === null || result.data.datas === undefined) {
      throw new HttpError(HttpErrorKind.PARSE, -1, '项目列表数据为空');
    }
    const items: ProjectItem[] = [];
    for (const dto of result.data.datas) {
      items.push(this.toItem(dto));
    }
    return new ProjectPage(items, result.data.over);
  }

  //DTO→UI 模型转换唯一发生地：author 兜底
  private toItem(dto: ProjectDto): ProjectItem {
    let author: string = dto.author;
    if (author === '') {
      author = dto.shareUser;
    }
    if (author === '') {
      author = '匿名作者';
    }
    return new ProjectItem(dto.id, dto.title, dto.desc, dto.envelopePic,
      author, dto.niceDate, dto.link);
  }
}

export const projectRepo = new ProjectRepository();
