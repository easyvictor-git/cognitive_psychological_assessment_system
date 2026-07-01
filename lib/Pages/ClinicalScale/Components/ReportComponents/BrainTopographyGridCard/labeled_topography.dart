import 'package:flutter/material.dart';

import 'eeg_topography.dart';

// 带标签的地形图包装
class LabeledTopography extends StatelessWidget {
  final String label;
  final Map<String, double>? channelIntensity;

  const LabeledTopography({super.key, required this.label, this.channelIntensity});

  @override
  Widget build(BuildContext context) {
    return Column(
      children: [
        Text(label,
            style: const TextStyle(fontSize: 8, color: Colors.grey),
            textAlign: TextAlign.center),
        const SizedBox(height: 2),
        Expanded(
          child: EEGTopography(channelIntensity: channelIntensity),
        ),
      ],
    );
  }
}
