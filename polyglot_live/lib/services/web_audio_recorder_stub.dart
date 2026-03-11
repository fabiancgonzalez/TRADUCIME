/// Stub para plataformas no-web
class WebAudioRecorder {
  bool get isRecording => false;
  
  static bool isMobileAndroid() => false;
  static bool isMobile() => false;
  
  Future<bool> startRecording() async => false;
  Future<String> stopAndTranscribe(String languageCode) async => '';
  void cancel() {}
  void dispose() {}
}
