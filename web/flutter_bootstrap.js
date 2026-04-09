{{flutter_js}}
{{flutter_build_config}}

const searchParams = new URLSearchParams(window.location.search);
const forceCanvasKitCpu = searchParams.get('ck_cpu') === '1';

const config = {
  // Reduce CanvasKit overlay-surface churn, which helps avoid renderer
  // context-loss instability on some GPU/browser combinations.
  canvasKitMaximumSurfaces: 1,
  ...(forceCanvasKitCpu ? { canvasKitForceCpuOnly: true } : {}),
};

_flutter.loader.load({
  config: config,
});
