import 'dart:io';
import 'package:http/http.dart' as http;
import 'package:path_provider/path_provider.dart';

class AudioService {
  // We'll update this URL after Railway deployment
  static const String _baseUrl = "http://localhost:8000";
  
  Future<File> processAudio(
    File audioFile, {
    required int silenceThreshold,
    required int minSilenceLength,
    required int keepSilence,
  }) async {
    try {
      var request = http.MultipartRequest('POST', Uri.parse('$_baseUrl/process-audio'));
      
      request.files.add(await http.MultipartFile.fromPath('file', audioFile.path));
      request.fields['silence_thresh'] = silenceThreshold.toString();
      request.fields['min_silence_len'] = minSilenceLength.toString();
      request.fields['keep_silence'] = keepSilence.toString();

      var response = await request.send();

      if (response.statusCode == 200) {
        final bytes = await response.stream.toBytes();
        final tempDir = await getTemporaryDirectory();
        final timestamp = DateTime.now().millisecondsSinceEpoch;
        final processedFile = File('${tempDir.path}/processed_audio_$timestamp.mp3');
        
        await processedFile.writeAsBytes(bytes);
        return processedFile;
      } else {
        final errorBody = await response.stream.bytesToString();
        throw Exception('Server error: ${response.statusCode} - $errorBody');
      }
    } catch (e) {
      throw Exception('Network error: $e');
    }
  }
  
  void dispose() {}
}