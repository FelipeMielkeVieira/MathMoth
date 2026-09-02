import os

import numpy as np
import onnx
from onnx import TensorProto, helper


BASE_DIR = os.path.dirname(os.path.dirname(__file__))
MODEL_DIR = os.path.join(BASE_DIR, 'model')


# create a tiny ONNX model: input -> reshape -> matmul -> add -> output (N,10)
input_tensor = helper.make_tensor_value_info('input', TensorProto.FLOAT, ['N', 1, 28, 28])
W = np.zeros((784, 10), dtype=np.float32)
B = np.zeros((10,), dtype=np.float32)
W_init = helper.make_tensor('W', TensorProto.FLOAT, [784, 10], W.flatten())
B_init = helper.make_tensor('B', TensorProto.FLOAT, [10], B.flatten())
reshape_shape = helper.make_tensor('shape', TensorProto.INT64, [2], np.array([-1, 784], dtype=np.int64))
reshape_node = helper.make_node('Reshape', ['input', 'shape'], ['flat'], name='reshape')
matmul_node = helper.make_node('MatMul', ['flat', 'W'], ['matmul_out'], name='matmul')
add_node = helper.make_node('Add', ['matmul_out', 'B'], ['output'], name='add')
output_tensor = helper.make_tensor_value_info('output', TensorProto.FLOAT, ['N', 10])

graph = helper.make_graph(
    [reshape_node, matmul_node, add_node],
    'tiny_mnist',
    [input_tensor],
    [output_tensor],
    initializer=[W_init, B_init, reshape_shape],
)

model = helper.make_model(graph, producer_name='test')
model.opset_import[0].version = 11
os.makedirs(MODEL_DIR, exist_ok=True)
out_path = os.path.join(MODEL_DIR, 'digit_mnist_stub.onnx')
onnx.save(model, out_path)
print('Saved', out_path)
