import 'package:flutter/material.dart';

class SettingsWidget extends StatelessWidget {
  final double silenceThreshold;
  final double minSilenceLength;
  final double keepSilence;
  final ValueChanged<double> onSilenceThresholdChanged;
  final ValueChanged<double> onMinSilenceLengthChanged;
  final ValueChanged<double> onKeepSilenceChanged;

  const SettingsWidget({
    super.key,
    required this.silenceThreshold,
    required this.minSilenceLength,
    required this.keepSilence,
    required this.onSilenceThresholdChanged,
    required this.onMinSilenceLengthChanged,
    required this.onKeepSilenceChanged,
  });

  @override
  Widget build(BuildContext context) {
    return Card(
      elevation: 4,
      child: Padding(
        padding: const EdgeInsets.all(16.0),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                Icon(Icons.tune, color: Colors.blue[600]),
                const SizedBox(width: 8),
                const Text('Settings', style: TextStyle(fontSize: 18, fontWeight: FontWeight.bold)),
              ],
            ),
            const SizedBox(height: 20),
            
            _buildSliderSetting(
              label: 'Silence Threshold',
              value: silenceThreshold,
              min: -80,
              max: -20,
              divisions: 60,
              unit: 'dB',
              onChanged: onSilenceThresholdChanged,
              description: 'Lower values detect more silence',
            ),
            
            _buildSliderSetting(
              label: 'Min Silence Length',
              value: minSilenceLength,
              min: 100,
              max: 3000,
              divisions: 29,
              unit: 'ms',
              onChanged: onMinSilenceLengthChanged,
              description: 'Minimum silence duration to remove',
            ),
            
            _buildSliderSetting(
              label: 'Keep Silence',
              value: keepSilence,
              min: 0,
              max: 1000,
              divisions: 20,
              unit: 'ms',
              onChanged: onKeepSilenceChanged,
              description: 'How much silence to preserve',
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildSliderSetting({
    required String label,
    required double value,
    required double min,
    required double max,
    required int divisions,
    required String unit,
    required ValueChanged<double> onChanged,
    required String description,
  }) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Row(
          mainAxisAlignment: MainAxisAlignment.spaceBetween,
          children: [
            Text(label, style: const TextStyle(fontWeight: FontWeight.w500)),
            Text('${value.round()} $unit', style: TextStyle(color: Colors.blue[600])),
          ],
        ),
        Slider(
          value: value,
          min: min,
          max: max,
          divisions: divisions,
          onChanged: onChanged,
          activeColor: Colors.blue[600],
        ),
        Text(description, style: TextStyle(fontSize: 12, color: Colors.grey[600])),
        const SizedBox(height: 16),
      ],
    );
  }
}