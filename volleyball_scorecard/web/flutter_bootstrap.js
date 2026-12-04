{{flutter_js}}
{{flutter_build_config}}

_flutter.loader.load({
  config: {
    canvasKitBaseUrl: new URL('canvaskit/', document.baseURI).href,
    canvasKitVariant: 'full',
  },
  onEntrypointLoaded: async function (engineInitializer) {
    try {
      const appRunner = await engineInitializer.initializeEngine();
      await appRunner.runApp();
      window.volleyFlowFinishStartup?.();
    } catch (error) {
      window.volleyFlowStartupFailed?.(error);
    }
  },
}).catch((error) => window.volleyFlowStartupFailed?.(error));
