import '../../Enums/Game/game.dart';

const String kMemoryDecisionAssessmentComboId =
    'combo_memory_decision_eeg_battery';
const String kRxwkBreastStudyComboId = 'combo_rxwk_breast_study';

/// 固定研究组合的教学视频注册表。
///
/// 六院已有视频继续复用；新视频复制后使用语义化文件名，避免运行时依赖
/// 微信临时目录或不可辨认的原文件名。
class ResearchTeachingVideos {
  ResearchTeachingVideos._();

  static const sixthRoot = 'assets/videos/sixth_hospital';
  static const studyRoot = 'assets/videos/research_studies';

  static const nback = '$sixthRoot/N-back_Intro.mp4';
  static const pal = '$studyRoot/PAL_Intro.mp4';
  static const igt = '$studyRoot/IGT_Intro.mp4';
  static const rt = '$studyRoot/RT_Intro.mp4';
  static const dotProbe = '$studyRoot/DotProbe_Intro.mp4';

  static String? assetFor(String protocolId, Game game) {
    if (protocolId == kMemoryDecisionAssessmentComboId) {
      return switch (game) {
        Game.pal => pal,
        Game.nback => nback,
        Game.igt => igt,
        _ => null,
      };
    }
    if (protocolId == kRxwkBreastStudyComboId) {
      return switch (game) {
        Game.rt => rt,
        Game.dotProbe => dotProbe,
        Game.nback => nback,
        _ => null,
      };
    }
    return null;
  }
}
