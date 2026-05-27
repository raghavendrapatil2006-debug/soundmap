// lib/layers/layer4_audio/audio_web_bridge.dart
import 'package:flutter/widgets.dart';
import 'package:webview_flutter/webview_flutter.dart';

class AudioWebBridge {
  WebViewController? _controller;
  bool _ready = false;

  Future<void> init() async {
    // Guard — don't reinitialise if already done
    if (_controller != null) return;

    _controller = WebViewController()
      ..setJavaScriptMode(JavaScriptMode.unrestricted)
      ..addJavaScriptChannel(
        'FlutterBridge',
        onMessageReceived: (msg) {
          if (msg.message == 'ready') _ready = true;
        },
      )
      ..loadFlutterAsset('assets/audio/spatial_audio.html');
  }

  Widget buildHiddenWebView() {
    return SizedBox(
      width: 1,
      height: 1,
      child: WebViewWidget(controller: _controller!),
    );
  }

  Future<void> playHazard({
    required String hazardType,
    required double pan,
    required double gain,
  }) async {
    if (!_ready || gain < 0.04) return;
    final safePan = pan.clamp(-1.0, 1.0);
    final safeGain = gain.clamp(0.0, 1.0);
    await _controller?.runJavaScript(
      'playHazard("$hazardType", $safePan, $safeGain)',
    );
  }

  Future<void> setDuckGain(double gain) async {
    if (!_ready) return;
    await _controller?.runJavaScript('setMasterGain(${gain.clamp(0.0, 1.0)})');
  }
}
