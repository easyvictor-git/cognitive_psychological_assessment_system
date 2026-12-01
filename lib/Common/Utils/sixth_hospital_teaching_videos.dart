import 'package:cognitive_psychological_assessment_system/Enums/Game/game.dart';

/// 六院认知测试：有教学视频的范式 → assets 路径；MOT / 闭眼静息无视频。
class SixthHospitalTeachingVideos {
  SixthHospitalTeachingVideos._();

  static const root = 'assets/videos/sixth_hospital';

  static const goNoGo = '$root/GoNoGo_Intro.mp4';
  static const stroop = '$root/Stroop_Intro.mp4';
  static const rvp = '$root/RVP_Intro.mp4';
  static const cgt = '$root/CGT_Intro.mp4';
  static const nback = '$root/N-back_Intro.mp4';
  static const swm = '$root/SWM_Intro.mp4';
  static const wcst = '$root/WCST_Intro.mp4';

  static String? assetFor(Game game) {
    switch (game) {
      case Game.goNoGo:
        return goNoGo;
      case Game.stroop:
        return stroop;
      case Game.rvp:
        return rvp;
      case Game.cgt:
        return cgt;
      case Game.nback:
        return nback;
      case Game.swm:
        return swm;
      case Game.wcst:
        return wcst;
      default:
        return null;
    }
  }

  static String startButtonLabelFor(Game game) {
    return assetFor(game) == null ? '进入范式练习和范式' : '进入教学视频';
  }
}
