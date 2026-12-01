"""Rewrites the two ConvInteger weights of the recitation model from int8 to uint8, so ONNX Runtime 1.20 (the
newest that runs on iOS 15.0, ios/onnxruntime-c.podspec) can run the model: before 1.24 its CPU ConvInteger
takes uint8 weights only, and with int8 ones the session does not open ("Could not find an implementation for
ConvInteger(10)"), so the iPhone listened with Apple's speech recognition instead.

The rewrite is exact: each weight w becomes w + 128 and its zero point 0 becomes 128, so w - zero point, all
that ConvInteger computes with, is the same, and so is every output of the model, bit for bit.

  python uint8_conv_weights.py <Hisnlabs/tajweed-v2 onnx/model-int8.onnx> <output .onnx>

Needs: onnx numpy.
"""
import sys

import numpy as np
import onnx
from onnx import numpy_helper

source, out = sys.argv[1], sys.argv[2]
model = onnx.load(source)
graph = model.graph
initializers = {item.name: item for item in graph.initializer}
uses = {}
for node in graph.node:
    for name in node.input:
        uses[name] = uses.get(name, 0) + 1


def replace(name, array):
    tensor = initializers[name]
    tensor.CopyFrom(numpy_helper.from_array(array, name))


rewritten = 0
for node in graph.node:
    if node.op_type != 'ConvInteger':
        continue
    weight, zero = node.input[1], node.input[3] if len(node.input) > 3 else ''
    w = numpy_helper.to_array(initializers[weight])
    if w.dtype == np.uint8:
        continue
    assert w.dtype == np.int8 and uses[weight] == 1, weight
    assert zero and uses[zero] == 1, f'{node.name}: no zero point of its own'
    z = numpy_helper.to_array(initializers[zero])
    assert z.dtype == np.int8, zero
    replace(weight, (w.astype(np.int16) + 128).astype(np.uint8))
    replace(zero, (z.astype(np.int16) + 128).astype(np.uint8))
    rewritten += 1

onnx.checker.check_model(model)
onnx.save(model, out)
print(f'{rewritten} ConvInteger weights now uint8')
