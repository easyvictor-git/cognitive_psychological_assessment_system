import 'package:cognitive_psychological_assessment_system/Pages/Setings/task_settings.dart';
import 'package:cognitive_psychological_assessment_system/Pages/config.dart';
import 'package:cognitive_psychological_assessment_system/Pages/card.dart';
import 'package:cognitive_psychological_assessment_system/Pages/dotprobe.dart';
import 'package:cognitive_psychological_assessment_system/Pages/fert.dart';
import 'package:cognitive_psychological_assessment_system/Pages/gonogo.dart';
import 'package:cognitive_psychological_assessment_system/Pages/igt.dart';
import 'package:cognitive_psychological_assessment_system/Pages/nback.dart';
import 'package:cognitive_psychological_assessment_system/Pages/tmt.dart';
import 'package:cognitive_psychological_assessment_system/Pages/wcst.dart';
import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';

import '../Pages/stroop.dart';
import '../Pages/ClinicalScale/scale_mchatr.dart';
import '../Pages/ClinicalScale/scale_mmse.dart';
import '../Pages/ClinicalScale/scale_moca.dart';
import '../States/global_state.dart';
import '../main.dart';

final GlobalState globalState = GlobalState.getInstance();
final GoRouter router = GoRouter(
  initialLocation: '/',
  routes: <RouteBase>[
    // 首页
    GoRoute(
      path: '/',
      pageBuilder: (context, state) {
        return CustomTransitionPage(
          key: state.pageKey,
          child: const MainDashboard(),
          transitionsBuilder: (context, animation, secondaryAnimation, child) {
            return child;
          },
        );
      },
    ),
    // Task Settings
    GoRoute(
      path: '/task_settings',
      // builder: (BuildContext context, GoRouterState state) => const TaskSettings(),
      builder: (BuildContext context, GoRouterState state) => const AdminDashboardApp(),
    ),
    // 色词干扰
    GoRoute(
      path: '/stroop',
      builder: (BuildContext context, GoRouterState state) => const StroopPage(),
    ),
    GoRoute(
      path: '/stroop_game_page',
      builder: (BuildContext context, GoRouterState state) {
        final parameter = state.extra as Map;
        return StroopGamePage(totalTrials: parameter["totalTrials"], timeDifficultyLevel: parameter["startLevel"] as int? ?? 4, adaptiveEnabled: parameter["adaptiveEnabled"] ?? true, colorCount: parameter["colorCount"] as int? ?? 4, conflictRate: parameter["conflictRate"] as double? ?? 0.75);
      },
    ),
    GoRoute(
      path: '/stroop_instruction_page',
      builder: (BuildContext context, GoRouterState state) {
        final parameter = state.extra as Map;
        return StroopInstructionPage(totalTrials: parameter["totalTrials"], timeDifficultyLevel: parameter["startLevel"] as int? ?? 4, adaptiveEnabled: parameter["adaptiveEnabled"] ?? true, colorCount: parameter["colorCount"] as int? ?? 4, conflictRate: parameter["conflictRate"] as double? ?? 0.75);
      },
    ),
    // 记忆翻牌
    GoRoute(
      path: '/card',
      builder: (BuildContext context, GoRouterState state) => const CardPage(),
    ),
    GoRoute(
      path: '/card_instruction_page',
      builder: (BuildContext context, GoRouterState state) {

        final parameter = state.extra as Map;
        // 处理 selectedPresetIndex：-1 表示自定义模式，应该设置为 null
        int? _selectedPresetIndex = 0; // 默认 Level 1
        int? savedIndex = parameter['selectedPresetIndex'] as int?;
        if (savedIndex == -1) {
          _selectedPresetIndex = null; // 自定义模式
        } else {
          _selectedPresetIndex = savedIndex ?? 0;
        }

        int _customRows = parameter['customRows'] as int? ?? 2;
        int _customCols = parameter['customCols'] as int? ?? 2;
        int _customPeek = parameter['customPeek'] as int? ?? 1;

        final config = GameConfiguration(
            maxDurationSeconds: (parameter['maxDuration'] as num?)?.toInt()?? 180,
            maxTrials: (parameter['maxTrials'] as num?)?.toInt() ?? 10,
            useAdaptive: parameter['useAdaptive'] as bool? ?? true,
            startRows: _customRows,
            startCols: _customCols,
            startLevelIndex: _selectedPresetIndex ?? -1,
            prePeekTime: _customPeek
        );
        return CardInstructionPage(config: config);
      },
    ),
    // Dot-Probe
    GoRoute(
      path: '/dot_probe',
      builder: (BuildContext context, GoRouterState state) => const DotProbePage(),
    ),
    GoRoute(
      path: '/dot_probe_instruction_page',
      builder: (BuildContext context, GoRouterState state) {
        final parameter = state.extra as Map;
        DotProbeDifficultyParams params = DotProbeDifficultyParams(
          level: parameter['selectedLevel'] as int? ?? 3,
          stimDuration: parameter['stimDuration'] as int? ?? 500,
          responseWindow: parameter['responseWindow'] as int? ?? 1500,
          probeOpacity: (parameter['opacityVal'] as num?)?.toDouble() ?? 0.6,
          isDiscrimination: parameter['isDiscrTask'] as bool? ?? false,
        );

        DotProbeGameConfig config = DotProbeGameConfig(
          maxDurationSeconds: (parameter['maxDuration'] as num?)?.toInt() ?? 300,
          maxTrials: (parameter['maxTrials'] as num?)?.toInt() ?? 40,
          adaptiveEnabled: parameter['adaptiveEnabled'] as bool? ?? true,
          startParams: params,
        );

        return DotProbeInstructionPage(config: config);
      },
    ),
    // TMT
    GoRoute(
      path: '/tmt',
      builder: (BuildContext context, GoRouterState state) => const TMTPage(),
    ),
    GoRoute(
      path: '/tmt_instruction_page',
      builder: (BuildContext context, GoRouterState state) {
        final parameter = state.extra as Map;
        TMTGameConfig config = TMTGameConfig(
          maxDurationSeconds: (parameter['maxDuration'] as num?)?.toInt() ?? 120,
          maxTrials: (parameter['maxTrials'] as num?)?.toInt() ?? 20,
          adaptiveEnabled: parameter['adaptiveEnabled'] as bool? ?? true,
          startLevel: parameter['selectedLevel'] as int? ?? 1,
        );

        return TMTInstructionPage(config: config);
      },
    ),
    // Igt
    GoRoute(
      path: '/igt',
      builder: (BuildContext context, GoRouterState state) => const IgtPage(),
    ),
    GoRoute(
      path: '/igt_instruction_page',
      builder: (BuildContext context, GoRouterState state) {

        final parameter = state.extra as Map;

        // 处理预设索引：-1 表示自定义
        int? savedIdx = parameter['selectedPresetIndex'] as int?;
        int? _selectedPresetIndex = (savedIdx == -1) ? null : (savedIdx ?? 2);

        double _customClarity = (parameter['customClarity'] as num?)?.toDouble() ?? 2.0;

        final List<DifficultyPreset> kPresets = [
          const DifficultyPreset(1, "Level 1: 入门 (黑白分明)", 4.0), // 坏牌惩罚极大，容易识别
          const DifficultyPreset(2, "Level 2: 简单 (明显陷阱)", 3.0),
          const DifficultyPreset(3, "Level 3: 普通 (标准IGT)", 2.0),
          const DifficultyPreset(4, "Level 4: 困难 (模糊边界)", 1.5),
          const DifficultyPreset(5, "Level 5: 专家 (极难分辨)", 1.1), // 坏牌只比好牌稍微差一点点
        ];

        // 如果有预设索引，按预设覆盖自定义值
        if (_selectedPresetIndex != null &&
            _selectedPresetIndex! >= 0 &&
            _selectedPresetIndex! < kPresets.length) {
          _customClarity = kPresets[_selectedPresetIndex!].penaltyClarity;
        }

        final config = IgtGameConfig(
          maxDuration: (parameter['maxDuration'] as num?)?.toInt() ?? 120,
          maxTrials: (parameter['maxTrials'] as num?)?.toInt() ?? 50,
          isAdaptive: parameter['useAdaptive'] as bool? ?? true,
          startPenaltyClarity: _customClarity,
          startLevelDisplay: _selectedPresetIndex != null ? kPresets[_selectedPresetIndex!].level : -1,
        );
        return InstructionPage(config: config,);
      },
    ),
    // Gonogo
    GoRoute(
      path: '/gonogo',
      builder: (BuildContext context, GoRouterState state) => const GonogoPage(),
    ),
    // Gonogo
    GoRoute(
      path: '/gonogo_tutorial_view',
      builder: (BuildContext context, GoRouterState state) {
        final parameter = state.extra as Map;
        // 使用默认的难度参数
        GoNoGoDifficultyParams startParams = GoNoGoDifficultyParams(
          label: "Custom",
          timePressure: 0.0,
          inhibitionLoad: 0.0,
          perceptionLoad: 0.0,
          unpredictability: 0.0,
        );

        return GonogoTutorialView(
            maxDuration: (parameter['maxDuration'] as num?)?.toInt() ?? 60,
            maxTrials: (parameter['maxTrials'] as num?)?.toInt() ?? 50,
            isAdaptive: parameter['isAdaptive'] as bool? ?? true,
            startParams: startParams,
            stimulusDurationMs: parameter['stimulusDurationMs'] as int? ?? 2000,
            goProportion: (parameter['goProportion'] as num?)?.toDouble() ?? 0.5,
            imageSimilarity: parameter['imageSimilarity'] as String? ?? 'high_contrast');
      },
    ),
    // Nback
    GoRoute(
      path: '/nback',
      builder: (BuildContext context, GoRouterState state) => const NBackPage(),
    ),
    GoRoute(
      path: '/tutorial_view',
      builder: (BuildContext context, GoRouterState state) {
        final parameter = state.extra as Map;
        NBackParams startParams;
        StimulusType type = StimulusType.values[parameter['stimulusTypeIdx'] as int? ?? 0];
        startParams = NBackParams(
          nValue: ((parameter['customNValue'] as num?)?.toDouble() ?? 1.0).toInt(),
          interStimulusIntervalMs: ((parameter['customISI'] as num?)?.toDouble() ?? 2000.0).toInt(),
          type: type,
        );
        return TutorialView(
            maxDuration: (parameter['maxDuration'] as num?)?.toInt() ?? 120,
            maxTrials: (parameter['maxTrials'] as num?)?.toInt() ?? 40,
            isAdaptive: parameter['isAdaptive'] as bool? ?? true,
            startParams: startParams);
      },
    ),
    // Fert
    GoRoute(
      path: '/fert',
      builder: (BuildContext context, GoRouterState state) => const FertPage(),
    ),
    GoRoute(
      path: '/fert_instruction_page',
      builder: (BuildContext context, GoRouterState state) {
        final parameter = state.extra as Map;

        final AppConfig config = AppConfig();
        config.maxDuration = parameter['maxDuration'] as int? ?? 120;
        config.maxTrials = parameter['maxTrials'] as int? ?? 20;
        config.isAdaptive = parameter['isAdaptive'] as bool? ?? true;
        config.startLevel = parameter['startLevel'] as int? ?? 3;
        config.difficultyFactor = (parameter['difficultyFactor'] as num?)?.toDouble() ?? 0.5;
        bool _usePresetLevel = parameter['usePresetLevel'] as bool? ?? true;

        if (_usePresetLevel) {
          config.difficultyFactor = (config.startLevel - 1) / 4.0;
        }

        return FertInstructionPage(config: config);
      },
    ),
    // WCST
    GoRoute(
      path: '/wcst',
      builder: (BuildContext context, GoRouterState state) => const WCSTMainController(),
    ),
    GoRoute(
      path: '/wcst_instruction_page',
      builder: (BuildContext context, GoRouterState state) {
        final parameter = state.extra as Map;
        return  const WCSTMainController(fromSetting: false);
      },
    ),
    // M-CHAT
    GoRoute(
      path: '/scale_mchatr',
      builder: (BuildContext context, GoRouterState state) => const MChatAssessmentPage(),
    ),
    // MMSE
    GoRoute(
      path: '/scale_mmse',
      builder: (BuildContext context, GoRouterState state) => const MMSEAssessmentPage(),
    ),
    // MoCA
    GoRoute(
      path: '/scale_moca',
      builder: (BuildContext context, GoRouterState state) => const MoCAAssessmentPage(),
    ),
  ],
);
