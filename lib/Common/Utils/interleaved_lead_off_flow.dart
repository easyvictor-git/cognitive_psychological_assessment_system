import 'package:flutter/material.dart';

import '../../States/combo_assessment_manager.dart';
import '../../Widget/lead_off_checkpoint_card.dart';
import '../../Widget/paradigm_tutorial_page.dart';
import 'lead_off_measurement_service.dart';

/// 说明页进入时静默启动间隙 LeadOff（不展示 UI，与说明/视频并行）。
void kickoffInterleavedLeadOffIfNeeded({String overlapContext = 'silent_background'}) {
  final combo = ComboAssessmentManager();
  if (!combo.isInComboMode || !combo.enableInterleavedLeadOff) return;
  LeadOffMeasurementService.instance.run(
    checkpointId: interleavedLeadOffCheckpointId(),
    checkpointLabel: interleavedLeadOffCheckpointLabel(),
    overlapContext: overlapContext,
    beforeItemIndex: combo.currentItemPosition,
    beforeParadigmCode: combo.currentItemCode,
  );
}

/// 进入正式范式前：已通过则立即返回；进行中或未通过则跳转专用检测页。
Future<bool> ensureInterleavedLeadOffBeforeParadigm(BuildContext context) async {
  final combo = ComboAssessmentManager();
  if (!combo.isInComboMode || !combo.enableInterleavedLeadOff) return true;

  final checkpointId = interleavedLeadOffCheckpointId();
  final checkpointLabel = interleavedLeadOffCheckpointLabel();
  final result = await LeadOffMeasurementService.instance.awaitIfRunningOrCached(
    checkpointId: checkpointId,
    checkpointLabel: checkpointLabel,
    overlapContext: 'paradigm_entry_gate',
    beforeItemIndex: combo.currentItemPosition,
    beforeParadigmCode: combo.currentItemCode,
  );
  if (result?.canContinue == true) return true;
  if (!context.mounted) return false;

  final ok = await Navigator.push<bool>(
    context,
    MaterialPageRoute(
      builder: (_) => LeadOffCheckpointGatePage(
        checkpointId: checkpointId,
        checkpointLabel: checkpointLabel,
        beforeItemIndex: combo.currentItemPosition,
        beforeParadigmCode: combo.currentItemCode,
      ),
    ),
  );
  return ok == true;
}
