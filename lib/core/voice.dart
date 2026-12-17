import 'package:flutter/foundation.dart';
import 'package:flutter_tts/flutter_tts.dart';
import 'package:speech_to_text/speech_to_text.dart';

enum HearingProblem {
  /// Không nghe thấy gì hoặc nghe không rõ; bé thử lại được.
  unclear,

  /// Máy không có bộ nhận giọng nói tiếng Việt, mất mạng, hoặc chưa được cấp quyền micro.
  unavailable,
}

/// Nghe bé đọc và đọc mẫu cho bé, dùng bộ giọng nói có sẵn của hệ điều hành.
class Voice {
  final _speech = SpeechToText();
  final _tts = FlutterTts();

  String _locale = 'vi_VN';
  bool _ttsReady = false;

  /// Kết quả tạm gần nhất của phiên nghe hiện tại.
  List<String> _partial = const [];

  void Function(List<String> guesses, {required bool isFinal})? _onHeard;
  void Function(HearingProblem problem)? _onProblem;

  /// Chuẩn bị micro, có thể làm hệ thống hỏi quyền. Trả về false nếu không dùng được.
  Future<bool> prepareHearing() async {
    try {
      if (!await _speech.initialize(onError: (e) => _fail(e.errorMsg), onStatus: _onStatus)) {
        return false;
      }
      // Danh sách ngôn ngữ của Android hay thiếu các tiếng chỉ chạy qua mạng. Không thấy tiếng Việt
      // thì vẫn thử; nếu thật sự không hỗ trợ, lần nghe đầu tiên sẽ báo lỗi và chuyển dạng bài.
      for (final locale in await _speech.locales()) {
        if (locale.localeId.toLowerCase().startsWith('vi')) _locale = locale.localeId;
      }
      return true;
    } catch (error) {
      debugPrint('Không khởi động được bộ nhận giọng nói: $error');
      return false;
    }
  }

  Future<void> listen({
    required void Function(List<String> guesses, {required bool isFinal}) onHeard,
    required void Function(HearingProblem problem) onProblem,
  }) async {
    await _tts.stop();
    _onHeard = onHeard;
    _onProblem = onProblem;
    try {
      await _speech.listen(
        onResult: (result) {
          final guesses = [for (final a in result.alternates) a.recognizedWords];
          final onHeard = _onHeard;
          if (result.finalResult) {
            _release();
          } else {
            _partial = guesses;
          }
          onHeard?.call(guesses, isFinal: result.finalResult);
        },
        listenOptions: SpeechListenOptions(
          localeId: _locale,
          cancelOnError: true,
          listenFor: const Duration(seconds: 20),
          pauseFor: const Duration(seconds: 4),
        ),
      );
    } catch (error) {
      debugPrint('Không nghe được: $error');
      _report(HearingProblem.unavailable);
    }
  }

  Future<void> stopListening() async {
    _release();
    await _speech.cancel();
  }

  void _onStatus(String status) {
    // Phiên nghe kết thúc mà không có kết quả cuối thì bộ nhận giọng nói không gọi onResult nữa.
    if (status == SpeechToText.doneStatus) _report(HearingProblem.unclear);
  }

  void _fail(String message) {
    const retryable = {
      'error_no_match', 'error_speech_timeout', 'error_busy', 'error_client', //
      'error_retry', 'error_request_cancelled',
    };
    _report(retryable.contains(message) ? HearingProblem.unclear : HearingProblem.unavailable);
  }

  void _report(HearingProblem problem) {
    final (onHeard, onProblem, partial) = (_onHeard, _onProblem, _partial);
    _release();
    // Có lúc bộ nhận giọng nói đã nghe ra chữ nhưng lại kết thúc bằng lỗi "không khớp". Khi đó kết
    // quả tạm chính là điều bé vừa đọc.
    if (problem == HearingProblem.unclear && partial.isNotEmpty) {
      onHeard?.call(partial, isFinal: true);
    } else {
      onProblem?.call(problem);
    }
  }

  void _release() {
    _onHeard = null;
    _onProblem = null;
    _partial = const [];
  }

  /// Chuẩn bị giọng đọc. Trả về false nếu máy không có giọng tiếng Việt.
  Future<bool> prepareSpeaking() async {
    try {
      if (defaultTargetPlatform == TargetPlatform.iOS) {
        await _tts.setIosAudioCategory(IosTextToSpeechAudioCategory.playAndRecord, [
          IosTextToSpeechAudioCategoryOptions.defaultToSpeaker,
        ]);
      }
      _ttsReady = await _tts.isLanguageAvailable('vi-VN') == true;
      if (_ttsReady) {
        await _tts.setLanguage('vi-VN');
        await _tts.setSpeechRate(0.4);
      }
    } catch (error) {
      debugPrint('Không khởi động được giọng đọc: $error');
      _ttsReady = false;
    }
    return _ttsReady;
  }

  Future<void> say(String text) async {
    if (_ttsReady) await _tts.speak(text);
  }

  Future<void> dispose() async {
    await stopListening();
    await _tts.stop();
  }
}
