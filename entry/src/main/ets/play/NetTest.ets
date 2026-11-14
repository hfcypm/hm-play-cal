import { apiClient } from '../common/ApiClient';
import { HttpResponse, HttpError } from 'network';

//httpbin /get 回显模型：验证 getForObject 泛型解析
class HttpBinEcho {
  url: string = '';
  origin: string = '';
}

//POST 请求体模型：JSON.stringify 需要显式类型，禁止裸对象字面量
class PostPayload {
  name: string;
  framework: string;

  constructor(name: string, framework: string) {
    this.name = name;
    this.framework = framework;
  }
}

/**
 * 网络框架测试页：GET 原始响应 / GET 泛型解析 / POST JSON
 * 三种用法覆盖框架主要 API 面
 */
@Component
export struct NetTest {
  @State result: string = '点击按钮发起请求';
  @State loading: boolean = false;

  build() {
    Column({ space: 12 }) {
      Text('网络请求框架测试')
        .fontSize(20)
        .fontWeight(FontWeight.Bold)
        .alignSelf(ItemAlign.Start);

      Button('GET 原始响应').width('100%').onClick(() => {
        this.doGet();
      });
      Button('GET 泛型解析').width('100%').onClick(() => {
        this.doGetParsed();
      });
      Button('POST JSON').width('100%').onClick(() => {
        this.doPost();
      });

      if (this.loading) {
        LoadingProgress().width(36).height(36);
      }

      Scroll() {
        Text(this.result)
          .fontSize(13)
          .fontColor(Color.Gray)
          .width('100%');
      }
      .layoutWeight(1)
      .backgroundColor('#F5F5F5')
      .borderRadius(8)
      .align(Alignment.TopStart)
      .padding(12);
    }
    .height('100%')
    .width('100%')
    .padding(16);
  }

  //用法1：拿原始响应（状态码/body/耗时），适合调试与非 JSON 场景
  async doGet(): Promise<void> {
    this.loading = true;
    this.result = '请求中…';
    try {
      const response: HttpResponse =
        await apiClient.get('/get', { 'platform': 'HarmonyOS', 'module': 'network' });
      this.result = `状态码: ${response.statusCode}  耗时: ${response.costMs}ms\n\n${response.body}`;
    } catch (error) {
      this.showError(error);
    } finally {
      this.loading = false;
    }
  }

  //用法2：泛型直达模型——非 2xx 或解析失败会抛 HttpError，成功直接拿到强类型对象
  async doGetParsed(): Promise<void> {
    this.loading = true;
    this.result = '请求中…';
    try {
      const echo: HttpBinEcho =
        await apiClient.getForObject<HttpBinEcho>('/get', { 'q': 'test' });
      this.result = `泛型解析成功\nurl: ${echo.url}\norigin: ${echo.origin}`;
    } catch (error) {
      this.showError(error);
    } finally {
      this.loading = false;
    }
  }

  //用法3：POST JSON——失败统一抛 HttpError（POST 不重试，防重复提交）
  async doPost(): Promise<void> {
    this.loading = true;
    this.result = '请求中…';
    try {
      const response: HttpResponse =
        await apiClient.post('/post', JSON.stringify(new PostPayload('Wendell', 'network')));
      this.result = `状态码: ${response.statusCode}  耗时: ${response.costMs}ms\n\n${response.body}`;
    } catch (error) {
      this.showError(error);
    } finally {
      this.loading = false;
    }
  }

  //错误统一收敛为 HttpError：kind 标分类（网络/超时/服务端/客户端/解析），code 标具体码
  showError(error: Object): void {
    const err: HttpError = error as HttpError;
    this.result = `请求失败\n${err.toString()}`;
  }
}
