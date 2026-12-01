import 'package:flutter/material.dart';
import 'package:cognitive_psychological_assessment_system/States/global_state.dart';

// 导入游戏页面
import '../Pages/match.dart';
import '../Pages/mole.dart';
import '../Pages/mot_game.dart';
import '../Pages/stroop_game.dart';
import '../Pages/puzzle.dart';
import '../Pages/schulte.dart';
import '../Pages/sudou.dart';

import '../Pages/dotprobe_game.dart';
import '../Pages/fert.dart';
import '../Pages/gonogo_game.dart';
import '../Pages/pal_game.dart';
import '../Pages/swm_game.dart';
import '../Pages/cgt_game.dart';
import '../Pages/rt_game.dart';
import '../Pages/motor_game.dart';
import '../Pages/soc_game.dart';
import '../Pages/raven_game.dart';
import '../Pages/igt_game.dart';
import '../Pages/nback_game.dart';
import '../Pages/tmt_game.dart';
import '../Pages/wcst_game.dart';
import '../Pages/sst_game.dart';
import '../Pages/fear_image_task.dart';
import '../Pages/eeg_baseline_game.dart';
import '../Pages/eog_calib_game.dart';
import '../Pages/eeg_record_game.dart';
import '../Pages/personal_eeg_calib_game.dart';

import '../Pages/rvp_game.dart';
import '../Pages/dms_game.dart';
import '../Pages/flanker_game.dart';

class GameUtils {

  Future<Map> renderGameParams(GlobalState globalState, String title) async {
    Map params = {};
    final globalDefaultParams = {
      'exportReport': true,
      'maxGameTimeSec': 100,
      'maxGameTrials': 20,
      'enableAutoProgression': true,
      'showInstructions': true,
    };
    final globalParams = await globalState.loadGameParams('common_params', globalDefaultParams);
    switch(title){
      case "Stroop 色词干扰":
        params = await globalState.loadGameParams('stroop_params', StroopTaskConfig().toJson());
        break;
      case "闪电定位器":
        final defaultParams = {
          'maxDuration': globalParams["maxGameTimeSec"] ?? 120,
          'maxTrials': globalParams["maxGameTrials"] ?? 20,
          'adaptiveEnabled': globalParams["enableAutoProgression"] ?? true,
          'selectedLevel': 3,
          'stimDuration': 500,
          'responseWindow': 1500,
          'opacityVal': 0.6,
          'isDiscrTask': false,
        };
        params = await globalState.loadGameParams('dotprobe', defaultParams);
        break;
      case "记忆寻宝图":
        final defaultParams = {
          'currentLevels': [1, 1], // 默认难度等级[1,1]
        };
        params = await globalState.loadGameParams('card', defaultParams);
        break;
      case "幸运挑战":
        final defaultParams = {
          'maxDuration': 0, // 取消时间限制
          'maxTrials': 100, // 固定100题
          'useAdaptive': globalParams["enableAutoProgression"] ?? true,
          'selectedPresetIndex': 2, // Level 3
          'customClarity': 2.0,
        };

        params = await globalState.loadGameParams('igt', defaultParams);
        break;
      case "信号守卫":
        final defaultParams = {
          'maxDuration': globalParams["maxGameTimeSec"] ?? 120,
          'maxTrials': globalParams["maxGameTrials"] ?? 20,
          'isAdaptive': globalParams["enableAutoProgression"] ?? true,
          'presetLevel': 1,
          'usePreset': true,
          'dimTime': 0.0,
          'dimInhibit': 0.0,
          'dimPercept': 0.0,
          'dimPredict': 0.0,
          "stimulusDurationLevel": 1,
          "stimulusDurationMs":2000,
          "goProportionLevel":1,
          "goProportion":0.5,
          "imageSimilarityLevel":1,
          "imageSimilarity":"high_contrast"
        };
        params = await globalState.loadGameParams('gonogo', defaultParams);
        break;
      case "时空回响":
        final defaultParams = {
          'maxDuration': globalParams["maxGameTimeSec"] ?? 120,
          'maxTrials': globalParams["maxGameTrials"] ?? 20,
          'isAdaptive': globalParams["enableAutoProgression"] ?? true,
          'usePreset': true,
          'presetLevel': 1,
          'customNValue': 1.0,
          'customISI': 2000.0,
          'customLure': 0.0,
          'stimulusTypeIdx': 0,
        };

        params = await globalState.loadGameParams('nback', defaultParams);
        break;
      case "数字字母迷宫":
        final defaultParams = {
          'maxDuration': globalParams["maxGameTimeSec"] ?? 120,
          'maxTrials': globalParams["maxGameTrials"] ?? 20,
          'adaptiveEnabled': globalParams["enableAutoProgression"] ?? true,
          'selectedLevel': 1,
        };

        params = await globalState.loadGameParams('tmt', defaultParams);
        break;
      case "情绪识别":
        final defaultParams = {
          'maxDuration': globalParams["maxGameTimeSec"] ?? 120,
          'maxTrials': globalParams["maxGameTrials"] ?? 20,
          'isAdaptive': true,
          'startLevel': 3,
          'difficultyFactor': 0.5,
          'usePresetLevel': true,
        };

        params = await globalState.loadGameParams('fert', defaultParams);
        break;
      case "秘密规则":
        final defaultParams = {
          'maxDuration': globalParams["maxGameTimeSec"] ?? 120,
          'maxTrials': globalParams["maxGameTrials"] ?? 20,
          'isAdaptive': globalParams["enableAutoProgression"] ?? true,
        };

        params = await globalState.loadGameParams('wcst', defaultParams);
        break;
      case "恐惧图片":
        final defaultParams = {
          'stimulusDurationMs': 2000,
          'interStimulusMs': 500,
          'countJointFear': 20,
          'countGeneralFear': 20,
          'countNeutral': 20,
        };
        params = await globalState.loadGameParams('fear_image_params', defaultParams);
        break;
      case "多目标追踪 (MOT)":
        params = await globalState.loadGameParams('mot_params', MOTTaskConfig().toJson());
        break;
      default:
        ;
    }
    return params;
  }

  Widget renderGameItemContent(String route, {dynamic extra}) {
    switch (route) {
    // Stroop 色词干扰
      case '/stroop':
      case '/stroop_configuration_view':
        return const StroopPage();
      case '/stroop_tutorial_view':
        return StroopTutorialView(config: extra as StroopTaskConfig? ?? StroopTaskConfig());

    // RVP 数字哨兵
      case '/rvp':
      case '/rvp_configuration_view':
        return const RvpPage();
      case '/rvp_tutorial_view':
        return RvpTutorialView(config: extra as RvpTaskConfig? ?? RvpTaskConfig());

    // Flanker 箭头冲突
      case '/flanker':
      case '/flanker_configuration_view':
        return const FlankerPage();
      case '/flanker_tutorial_view':
        return FlankerTutorialView(config: extra as FlankerTaskConfig? ?? FlankerTaskConfig());

    // DMS 延迟匹配样本
      case '/dms':
      case '/dms_configuration_view':
        return const DmsPage();
      case '/dms_tutorial_view':
        return DmsTutorialView(config: extra as DmsTaskConfig? ?? DmsTaskConfig());

    // PAL 配对联结学习
      case '/pal':
      case '/pal_configuration_view':
        return const PalPage();
      case '/pal_tutorial_view':
      case '/card_instruction_page':
        return PalTutorialView(config: extra as PalTaskConfig? ?? PalTaskConfig());
      case '/card':
        return renderGameItemContent('/pal_configuration_view');

    // Dot-Probe
      case '/dot_probe':
      case '/dot_probe_configuration_view':
        return const DotProbePage();
      case '/dotprobe_tutorial_view':
      case '/dot_probe_instruction_page':
        return DotProbeTutorialView(config: extra as DotProbeTaskConfig? ?? DotProbeTaskConfig());

    // TMT
      case '/tmt':
      case '/tmt_configuration_view':
        return const TmtPage();
      case '/tmt_tutorial_view':
      case '/tmt_instruction_page':
        return TmtTutorialView(config: extra as TmtTaskConfig? ?? TmtTaskConfig());

    // IGT
      case '/igt':
      case '/igt_configuration_view':
        return const IgtPage();
      case '/igt_tutorial_view':
      case '/igt_instruction_page':
        return IgtTutorialView(config: extra as IgtTaskConfig? ?? IgtTaskConfig());

    // Go/No-Go
      case '/gonogo':
      case '/gonogo_configuration_view':
        return const GonogoPage();
      case '/gonogo_tutorial_view':
        return GonogoTutorialView(config: extra as GonogoTaskConfig? ?? GonogoTaskConfig());

    // N-back
      case '/nback':
      case '/nback_configuration_view':
        return const NbackPage();
      case '/nback_tutorial_view':
        return NbackTutorialView(config: extra as NbackTaskConfig? ?? NbackTaskConfig());

    // Fert
      case '/fert':
        return const FertPage();
      case '/fert_instruction_page': {
        final params = extra as Map? ?? {};
        final config = FertPageConfig()
          ..maxDuration = params['maxDuration'] as int? ?? 120
          ..maxTrials = params['maxTrials'] as int? ?? 20
          ..isAdaptive = params['isAdaptive'] as bool? ?? true
          ..startLevel = params['startLevel'] as int? ?? 3
          ..difficultyFactor = (params['difficultyFactor'] as num?)?.toDouble() ?? 0.5;

        if (params['usePresetLevel'] as bool? ?? true) {
          config.difficultyFactor = (config.startLevel - 1) / 4.0;
        }
        return FertInstructionPage(config: config);
      }

    // WCST
      case '/wcst':
      case '/wcst_configuration_view':
        return const WcstPage();
      case '/wcst_tutorial_view':
      case '/wcst_instruction_page':
        return WcstTutorialView(config: extra as WcstTaskConfig? ?? WcstTaskConfig());

    // SST
      case '/sst':
      case '/sst_configuration_view':
        return const SSTPage();
      case '/sst_tutorial_view':
        return SSTTutorialView(config: extra as SSTTaskConfig? ?? SSTTaskConfig());

    // SWM
      case '/swm':
      case '/swm_configuration_view':
        return const SwmPage();
      case '/swm_tutorial_view':
        return SwmTutorialView(config: extra as SwmTaskConfig? ?? SwmTaskConfig());

    // CGT
      case '/cgt':
      case '/cgt_configuration_view':
        return const CgtPage();
      case '/cgt_tutorial_view':
        return CgtTutorialView(config: extra as CgtTaskConfig? ?? CgtTaskConfig());

    // RT
      case '/rt':
      case '/rt_configuration_view':
        return const RtPage();
      case '/rt_tutorial_view':
        return RtTutorialView(config: extra as RtTaskConfig? ?? RtTaskConfig());

    // Motor
      case '/motor':
      case '/motor_configuration_view':
        return const MotorPage();
      case '/motor_tutorial_view':
        return MotorTutorialView(config: extra as MotorTaskConfig? ?? MotorTaskConfig());

    // SOC
      case '/soc':
      case '/soc_configuration_view':
        return const SocPage();
      case '/soc_tutorial_view':
        return SocTutorialView(config: extra as SocTaskConfig? ?? SocTaskConfig());

    // Raven
      case '/raven':
      case '/raven_configuration_view':
        return const RavenPage();
      case '/raven_tutorial_view':
        return RavenTutorialView(config: extra as RavenTaskConfig? ?? RavenTaskConfig());

    // MOT
      case '/mot':
      case '/mot_configuration_view':
        return const MOTPage();
      case '/mot_tutorial_view':
        return MOTTutorialView(config: extra as MOTTaskConfig? ?? MOTTaskConfig());

    // 其他页面
      case '/fear_image':
        return const FearImagePage();
      case '/eeg_eyes_closed_view':
        return const EegEyesClosedPage();
      case '/eeg_eyes_open_view':
        return const EegEyesOpenPage();
      case '/eeg_corner_saccade_view':
        return const EegCornerSaccadePage();
      case '/eog_calib_view':
        return const EogCalibPage();
      case '/eeg_record_view':
        return const EegRecordPage();
      case '/eeg_calib_view':
        return const PersonalEegCalibPage();
      case '/match':
        return const MatchPage();
      case '/mole':
        return const MolePage();
      case '/puzzle':
        return const PuzzleGamePage();
      case '/schulte':
        return const SchulteGamePage();
      case '/sudou':
        return const SudokuGamePage();
      case '/tutorial_view':
        return renderGameItemContent('/nback_configuration_view');

      default:
        return Center(
          child: Text(
            '页面开发中...',
            style: TextStyle(color: Colors.grey[600]),
          ),
        );
    }
  }
}
