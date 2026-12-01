"""Opens the recitation model as the apps do and runs it once, in whatever ONNX Runtime is installed: CI runs it
in the versions of Android's build.gradle.kts and of ios/onnxruntime-c.podspec, as a model one of them cannot
open sends that phone to its speech recognition without a word (uint8_conv_weights.py says how it happened).

  python opens_in_runtime.py assets/recitation_model/model-int8.onnx

Needs: onnxruntime numpy.
"""
import sys

import numpy as np
import onnxruntime as ort

options = ort.SessionOptions()
options.intra_op_num_threads = 2
options.inter_op_num_threads = 1
options.graph_optimization_level = ort.GraphOptimizationLevel.ORT_ENABLE_ALL
with open(sys.argv[1], 'rb') as file:
    session = ort.InferenceSession(file.read(), options, providers=['CPUExecutionProvider'])
mel = np.zeros((1, 80, 600), np.float32)
(logprobs,) = session.run(['logprobs'], {'mel': mel, 'riwaya': np.zeros((1,), np.int64)})
assert logprobs.shape[:2] == (1, 300), logprobs.shape
print(f'ONNX Runtime {ort.__version__}: the model opens and runs')
