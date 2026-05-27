import 'package:flutter/material.dart';

import '../Colors/app_style.dart';

Widget paradigmConfigIntSlider({
  required String label,
  required int value,
  required int min,
  required int max,
  int step = 1,
  required ValueChanged<int> onChanged,
}) {
  final range = (max - min).clamp(1, 200);
  final divisions = step > 1 ? (range ~/ step).clamp(1, 100) : range.clamp(1, 100);
  return Padding(
    padding: const EdgeInsets.symmetric(vertical: 4, horizontal: 8),
    child: Row(
      children: [
        SizedBox(width: 132, child: Text(label, style: const TextStyle(fontSize: 13))),
        Expanded(
          child: Slider(
            value: value.toDouble().clamp(min.toDouble(), max.toDouble()),
            min: min.toDouble(),
            max: max.toDouble(),
            divisions: divisions,
            label: '$value',
            onChanged: (v) {
              var n = v.round();
              if (step > 1) {
                n = min + ((n - min) ~/ step) * step;
              }
              onChanged(n.clamp(min, max));
            },
          ),
        ),
        SizedBox(width: 52, child: Text('$value', textAlign: TextAlign.end)),
      ],
    ),
  );
}

ExpansionTile paradigmConfigEegMarkersTile({required List<String> markerLines}) {
  return ExpansionTile(
    title: const Text('EEG 打标点', style: TextStyle(fontWeight: FontWeight.bold)),
    children: [
      Padding(
        padding: const EdgeInsets.fromLTRB(16, 0, 16, 12),
        child: Text(
          '行为 JSON → phaseMarkers（对齐 CSV timestamp_ms）：\n${markerLines.map((m) => '· $m').join('\n')}',
          style: const TextStyle(fontSize: 13, color: AppStyle.textSub, height: 1.45),
        ),
      ),
    ],
  );
}
