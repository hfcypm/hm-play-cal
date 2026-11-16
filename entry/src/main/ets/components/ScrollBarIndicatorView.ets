/**
 * 自绘滚动条 + 阅读进度浮标（Canvas 绘制二合一覆盖层）：
 * - 隐藏 Web 系统滚动条后由本组件接管：右侧细胶囊 thumb（4vp 宽，距右缘 3vp），
 *   长度 = 视口高/内容总高（最小 36vp），位置随阅读进度滑动
 * - 阅读进度浮标（东方财富样式）：thumb 左侧半透明黑胶囊展示百分比，
 *   垂直中心锚定 thumb 中心（夹在组件范围内防出界）
 * - thumb 与浮标在同一张 Canvas、同一次重绘中由同一个 percent 画出 → 完全同步（构造保证）
 * - 数据源全部由宿主（PowerWebView）传入：
 *   percent = 逐帧 onScroll.yOffset 驱动（与网页滚动同相同源，零桥接延迟）；
 *   maxScrollVp = JS 低频校准的分母（thumb 长度依据）；visible = 滚动显隐（透明度动画过渡）
 * - hitTestBehavior(None)：覆盖层不拦截触摸，手势全部透传给下层 Web
 */
@Component
export struct ScrollBarIndicatorView {
  //阅读进度 0-100（浮点）：宿主逐帧更新，变化即重绘
  @Prop @Watch('redraw') percent: number = 0;
  //可见性：宿主控制（滚动中 true / 停滚 false），透明度 200ms 过渡
  @Prop visible: boolean = false;
  //页面最大可滚动高度（vp）：宿主 JS 校准后传入，决定 thumb 长度；0=未知按整条画
  @Prop @Watch('redraw') maxScrollVp: number = 0;
  //画布上下文（抗锯齿）：默认单位 vp，与绘制坐标、字号保持一致
  private renderSettings: RenderingContextSettings = new RenderingContextSettings(true);
  private canvasContext: CanvasRenderingContext2D = new CanvasRenderingContext2D(this.renderSettings);

  build() {
    Canvas(this.canvasContext)
      .width('100%')
      .height('100%')
      .onReady(() => {
        this.redraw();
      })
      //尺寸变化（旋转/折叠/布局）后重绘
      .onAreaChange((_oldValue: Area, _newValue: Area) => {
        this.redraw();
      })
      //覆盖层不响应触摸测试：手势透传给下层 Web
      .hitTestBehavior(HitTestMode.None)
      //显隐过渡：滚动中 且 进度≥1% 才显示（低于 1% 不展示，也绝不显示 0%），200ms 淡入淡出
      .opacity(this.visible && this.percent >= 1 ? 1 : 0)
      .animation({ duration: 200, curve: Curve.EaseOut });
  }

  //重绘入口：thumb 与浮标同一次画布绘制 → 两者天然完全同步
  private redraw(): void {
    const ctx: CanvasRenderingContext2D = this.canvasContext;
    const w: number = ctx.width;
    const h: number = ctx.height;
    if (w <= 0 || h <= 0) {
      return;
    }
    ctx.clearRect(0, 0, w, h);

    //thumb 几何：长度 = 视口/内容比（夹在 [36, h]），顶部随进度在行程内滑动
    const ratio: number = this.maxScrollVp > 0 ? h / (this.maxScrollVp + h) : 1;
    const thumbHeight: number = Math.max(36, Math.min(h, h * ratio));
    const thumbTop: number = (h - thumbHeight) * this.percent / 100;
    const thumbWidth: number = 4;
    const thumbRight: number = w - 3;
    ctx.fillStyle = 'rgba(0, 0, 0, 0.35)';
    this.fillCapsule(thumbRight - thumbWidth, thumbTop, thumbWidth, thumbHeight);

    //进度浮标：thumb 左侧黑胶囊，垂直中心锚定 thumb 中心（夹在组件内防出界）
    //展示数据最小 1%：进度向下取整后不出现 0
    const label: string = `${Math.max(1, Math.round(this.percent))}%`;
    ctx.font = 'normal normal 11vp sans-serif';
    const popWidth: number = ctx.measureText(label).width + 16;
    const popHeight: number = 22;
    const popX: number = thumbRight - thumbWidth - 8 - popWidth;
    let popCenterY: number = thumbTop + thumbHeight / 2;
    if (popCenterY < popHeight / 2) {
      popCenterY = popHeight / 2;
    }
    if (popCenterY > h - popHeight / 2) {
      popCenterY = h - popHeight / 2;
    }
    ctx.fillStyle = 'rgba(17, 24, 39, 0.45)';
    this.fillCapsule(popX, popCenterY - popHeight / 2, popWidth, popHeight);
    ctx.fillStyle = '#FFFFFF';
    ctx.textAlign = 'center';
    ctx.textBaseline = 'middle';
    ctx.fillText(label, popX + popWidth / 2, popCenterY);
  }

  //胶囊填充：圆角 = 宽/高较小者的一半，四段圆弧自动连线闭合
  private fillCapsule(x: number, y: number, w: number, h: number): void {
    const ctx: CanvasRenderingContext2D = this.canvasContext;
    const r: number = Math.min(w, h) / 2;
    ctx.beginPath();
    ctx.arc(x + r, y + r, r, Math.PI, Math.PI * 1.5);
    ctx.arc(x + w - r, y + r, r, Math.PI * 1.5, Math.PI * 2);
    ctx.arc(x + w - r, y + h - r, r, 0, Math.PI * 0.5);
    ctx.arc(x + r, y + h - r, r, Math.PI * 0.5, Math.PI);
    ctx.closePath();
    ctx.fill();
  }
}
