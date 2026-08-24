import 'package:cognitive_psychological_assessment_system/Pages/eog_calib_task_config.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  test('corner sequence is five clockwise slots with stable seed', () {
    final a = EogCalibSequence.generate(seed: 42);
    final b = EogCalibSequence.generate(seed: 42);
    expect(a.digits, hasLength(5));
    expect(a.digits, orderedEquals(b.digits));
    expect(
      a.steps.map((s) => s.slot.name).toList(),
      orderedEquals([
        'tl',
        'tr',
        'br',
        'bl',
        'tlReturn',
      ]),
    );
  });
}
