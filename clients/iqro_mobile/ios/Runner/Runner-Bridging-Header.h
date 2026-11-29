#import "GeneratedPluginRegistrant.h"

// ONNX Runtime's one entry point (onnxruntime_c_api.h; the pod onnxruntime-c,
// linked statically). Declared here rather than through its header: the app
// only hands the address to Dart (RecitationMicPlugin), which calls the API.
const void *OrtGetApiBase(void);
