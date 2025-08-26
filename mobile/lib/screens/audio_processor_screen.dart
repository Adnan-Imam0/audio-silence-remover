import 'package:flutter/material.dart';
import 'package:file_picker/file_picker.dart';
import 'dart:io';
import '../services/audio_service.dart';
import '../widgets/audio_player_widget.dart';
import '../widgets/settings_widget.dart';

class AudioProcessorScreen extends StatefulWidget {
  const AudioProcessorScreen({super.key});

  @override
  _AudioProcessorScreenState createState() => _AudioProcessorScreenState();
}

class _AudioProcessorScreenState extends State<AudioProcessorScreen> {
  final AudioService _audioService = AudioService();
  
  File? _selectedFile;
  File? _processedFile;
  bool _isProcessing = false;
  String? _processingStatus;
  
  // Settings
  double _silenceThreshold = -50;
  double _minSilenceLength = 1000;
  double _keepSilence = 200;
  
  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text('Audio Silence Remover'),
        actions: [
          IconButton(
            icon: const Icon(Icons.info_outline),
            onPressed: _showAboutDialog,
          ),
        ],
      ),
      body: SingleChildScrollView(
        padding: const EdgeInsets.all(16.0),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            _buildFileSelectionCard(),
            const SizedBox(height: 16),
            SettingsWidget(
              silenceThreshold: _silenceThreshold,
              minSilenceLength: _minSilenceLength,
              keepSilence: _keepSilence,
              onSilenceThresholdChanged: (value) => setState(() => _silenceThreshold = value),
              onMinSilenceLengthChanged: (value) => setState(() => _minSilenceLength = value),
              onKeepSilenceChanged: (value) => setState(() => _keepSilence = value),
            ),
            const SizedBox(height: 16),
            _buildProcessButton(),
            if (_processingStatus != null) ...[
              const SizedBox(height: 16),
              Card(
                child: Padding(
                  padding: const EdgeInsets.all(16.0),
                  child: Text(
                    _processingStatus!,
                    style: const TextStyle(fontSize: 14),
                    textAlign: TextAlign.center,
                  ),
                ),
              ),
            ],
            const SizedBox(height: 16),
            if (_processedFile != null)
              AudioPlayerWidget(
                originalFile: _selectedFile,
                processedFile: _processedFile!,
                onShare: _shareFile,
              ),
          ],
        ),
      ),
    );
  }

  Widget _buildFileSelectionCard() {
    return Card(
      elevation: 4,
      child: Padding(
        padding: const EdgeInsets.all(16.0),
        child: Column(
          children: [
            Icon(Icons.audio_file, size: 48, color: Colors.blue[600]),
            const SizedBox(height: 16),
            ElevatedButton.icon(
              onPressed: _pickAudioFile,
              icon: const Icon(Icons.folder_open),
              label: const Text('Select Audio File'),
              style: ElevatedButton.styleFrom(
                padding: const EdgeInsets.symmetric(horizontal: 24, vertical: 12),
              ),
            ),
            if (_selectedFile != null) ...[
              const SizedBox(height: 12),
              Container(
                padding: const EdgeInsets.all(8),
                decoration: BoxDecoration(
                  color: Colors.blue[50],
                  borderRadius: BorderRadius.circular(8),
                ),
                child: Row(
                  children: [
                    const Icon(Icons.check_circle, color: Colors.green, size: 20),
                    const SizedBox(width: 8),
                    Expanded(
                      child: Text(
                        _selectedFile!.path.split('/').last,
                        style: const TextStyle(fontSize: 12, fontWeight: FontWeight.w500),
                        overflow: TextOverflow.ellipsis,
                      ),
                    ),
                  ],
                ),
              ),
            ],
          ],
        ),
      ),
    );
  }

  Widget _buildProcessButton() {
    return ElevatedButton(
      onPressed: _selectedFile != null && !_isProcessing ? _processAudio : null,
      style: ElevatedButton.styleFrom(
        backgroundColor: Colors.blue[600],
        foregroundColor: Colors.white,
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
      ),
      child: SizedBox(
        height: 56,
        child: _isProcessing 
          ? const Row(
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                SizedBox(
                  width: 20,
                  height: 20,
                  child: CircularProgressIndicator(strokeWidth: 2, color: Colors.white),
                ),
                SizedBox(width: 12),
                Text('Processing...'),
              ],
            )
          : const Row(
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                Icon(Icons.auto_fix_high),
                SizedBox(width: 8),
                Text('Remove Silence'),
              ],
            ),
      ),
    );
  }

  Future<void> _pickAudioFile() async {
    try {
      FilePickerResult? result = await FilePicker.platform.pickFiles(
        type: FileType.audio,
        allowedExtensions: ['mp3', 'wav', 'm4a', 'aac', 'ogg', 'flac'],
      );

      if (result != null) {
        setState(() {
          _selectedFile = File(result.files.single.path!);
          _processedFile = null;
          _processingStatus = null;
        });
      }
    } catch (e) {
      _showErrorSnackBar('Error selecting file: $e');
    }
  }

  Future<void> _processAudio() async {
    if (_selectedFile == null) return;

    setState(() {
      _isProcessing = true;
      _processingStatus = 'Uploading audio file...';
    });

    try {
      setState(() => _processingStatus = 'Processing audio...');
      
      final processedFile = await _audioService.processAudio(
        _selectedFile!,
        silenceThreshold: _silenceThreshold.round(),
        minSilenceLength: _minSilenceLength.round(),
        keepSilence: _keepSilence.round(),
      );

      setState(() {
        _processedFile = processedFile;
        _processingStatus = 'Audio processed successfully!';
      });

      _showSuccessSnackBar('Audio processed successfully!');
      
    } catch (e) {
      setState(() => _processingStatus = 'Error: $e');
      _showErrorSnackBar('Processing failed: $e');
    } finally {
      setState(() => _isProcessing = false);
    }
  }

  Future<void> _shareFile() async {
    if (_processedFile != null) {
      try {
        // For now, just show the file path - you can implement sharing later
        _showSuccessSnackBar('File saved at: ${_processedFile!.path}');
      } catch (e) {
        _showErrorSnackBar('Error sharing file: $e');
      }
    }
  }

  void _showSuccessSnackBar(String message) {
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Row(
          children: [
            const Icon(Icons.check_circle, color: Colors.white),
            const SizedBox(width: 8),
            Expanded(child: Text(message)),
          ],
        ),
        backgroundColor: Colors.green,
      ),
    );
  }

  void _showErrorSnackBar(String message) {
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Row(
          children: [
            const Icon(Icons.error, color: Colors.white),
            const SizedBox(width: 8),
            Expanded(child: Text(message)),
          ],
        ),
        backgroundColor: Colors.red,
      ),
    );
  }

  void _showAboutDialog() {
    showDialog(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('About'),
        content: const Text('Audio Silence Remover v1.0\n\nRemoves silence from audio files to make them more compact and easier to listen to.'),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context),
            child: const Text('OK'),
          ),
        ],
      ),
    );
  }

  @override
  void dispose() {
    _audioService.dispose();
    super.dispose();
  }
}