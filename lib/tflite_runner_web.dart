import 'dart:js_interop';
import 'dart:typed_data';

@JS('batikTflite.loadModel')
external JSPromise<JSBoolean> _jsLoadModel(
    JSString modelId, JSUint8Array modelBytes);

@JS('batikTflite.predict')
external JSFloat64Array _jsPredict(
    JSString modelId, JSFloat32Array input, JSNumber inputSize);

@JS('batikTflite.dispose')
external void _jsDispose(JSString modelId);

class TfliteRunner {
  static int _nextId = 0;
  final String _modelId = 'model_${_nextId++}';
  bool _loaded = false;

  bool get isReady => _loaded;

  Future<void> load({
    required Uint8List modelBytes,
    required int inputSize,
    required int numClasses,
  }) async {
    await _jsLoadModel(_modelId.toJS, modelBytes.toJS).toDart;
    _loaded = true;

    // Pemanasan awal dengan buffer input dan output bersih
    final warmupInput = Float32List(inputSize * inputSize * 3);
    final out = run(warmupInput, inputSize, numClasses);
    if (out.length != numClasses) {
      _loaded = false;
      throw StateError(
          'Output model (${out.length}) tidak cocok dengan $numClasses label.');
    }
  }

  List<double> run(Float32List input, int inputSize, int numClasses) {
    final jsOut = _jsPredict(_modelId.toJS, input.toJS, inputSize.toJS);
    return jsOut.toDart;
  }

  void dispose() {
    _loaded = false;
    _jsDispose(_modelId.toJS);
  }
}