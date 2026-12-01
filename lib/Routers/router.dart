import 'package:cognitive_psychological_assessment_system/Pages/session_data_manager_page.dart';
import 'package:cognitive_psychological_assessment_system/Pages/cloud_batch_report_page.dart';
import 'package:cognitive_psychological_assessment_system/Pages/ComboAssessment/combo_assessment_config_page.dart';
import 'package:cognitive_psychological_assessment_system/Pages/Setings/task_settings.dart';
import 'package:cognitive_psychological_assessment_system/Pages/config.dart';
import 'package:cognitive_psychological_assessment_system/Pages/dotprobe_game.dart';
import 'package:cognitive_psychological_assessment_system/Pages/fert.dart';
import 'package:cognitive_psychological_assessment_system/Pages/gonogo_game.dart';
import 'package:cognitive_psychological_assessment_system/Pages/gonogo_rpt.dart';
import 'package:cognitive_psychological_assessment_system/Pages/flanker_combined_rpt.dart';
import 'package:cognitive_psychological_assessment_system/Pages/sst_combined_rpt.dart';
import 'package:cognitive_psychological_assessment_system/Pages/nback_combined_rpt.dart';
import 'package:cognitive_psychological_assessment_system/Pages/dms_combined_rpt.dart';
import 'package:cognitive_psychological_assessment_system/Pages/rvp_combined_rpt.dart';
import 'package:cognitive_psychological_assessment_system/Pages/dotprobe_combined_rpt.dart';
import 'package:cognitive_psychological_assessment_system/Pages/pal_combined_rpt.dart';
import 'package:cognitive_psychological_assessment_system/Pages/rt_combined_rpt.dart';
import 'package:cognitive_psychological_assessment_system/Pages/wcst_combined_rpt.dart';
import 'package:cognitive_psychological_assessment_system/Pages/swm_combined_rpt.dart';
import 'package:cognitive_psychological_assessment_system/Pages/mot_combined_rpt.dart';
import 'package:cognitive_psychological_assessment_system/Pages/tmt_combined_rpt.dart';
import 'package:cognitive_psychological_assessment_system/Pages/soc_combined_rpt.dart';
import 'package:cognitive_psychological_assessment_system/Pages/igt_combined_rpt.dart';
import 'package:cognitive_psychological_assessment_system/Pages/cgt_combined_rpt.dart';
import 'package:cognitive_psychological_assessment_system/Pages/raven_combined_rpt.dart';
import 'package:cognitive_psychological_assessment_system/Pages/motor_combined_rpt.dart';
import 'package:cognitive_psychological_assessment_system/Pages/pal_game.dart';
import 'package:cognitive_psychological_assessment_system/Pages/swm_game.dart';
import 'package:cognitive_psychological_assessment_system/Pages/cgt_game.dart';
import 'package:cognitive_psychological_assessment_system/Pages/rt_game.dart';
import 'package:cognitive_psychological_assessment_system/Pages/motor_game.dart';
import 'package:cognitive_psychological_assessment_system/Pages/soc_game.dart';
import 'package:cognitive_psychological_assessment_system/Pages/raven_game.dart';
import 'package:cognitive_psychological_assessment_system/Pages/igt_game.dart';
import 'package:cognitive_psychological_assessment_system/Pages/match.dart';
import 'package:cognitive_psychological_assessment_system/Pages/mole.dart';
import 'package:cognitive_psychological_assessment_system/Pages/puzzle.dart';
import 'package:cognitive_psychological_assessment_system/Pages/schulte.dart';
import 'package:cognitive_psychological_assessment_system/Pages/sudou.dart';
import 'package:cognitive_psychological_assessment_system/Pages/nback_game.dart';
import 'package:cognitive_psychological_assessment_system/Pages/tmt_game.dart';
import 'package:cognitive_psychological_assessment_system/Pages/wcst_game.dart';
import 'package:cognitive_psychological_assessment_system/Pages/sst_game.dart';
import 'package:cognitive_psychological_assessment_system/Pages/fear_image_task.dart';
import 'package:cognitive_psychological_assessment_system/Pages/eeg_baseline_game.dart';
import 'package:cognitive_psychological_assessment_system/Pages/eog_calib_game.dart';
import 'package:cognitive_psychological_assessment_system/Pages/personal_eeg_calib_game.dart';
import 'package:cognitive_psychological_assessment_system/Pages/eeg_record_game.dart';
import 'package:cognitive_psychological_assessment_system/Pages/mot_game.dart';
import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';

import 'package:cognitive_psychological_assessment_system/Pages/stroop_game.dart';
import 'package:cognitive_psychological_assessment_system/Pages/stroop_combined_rpt.dart';
import 'package:cognitive_psychological_assessment_system/Pages/rvp_game.dart';
import 'package:cognitive_psychological_assessment_system/Pages/dms_game.dart';
import 'package:cognitive_psychological_assessment_system/Pages/flanker_game.dart';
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
    // 综合评估管理
    GoRoute(
      path: '/combo_assessment_config',
      builder: (BuildContext context, GoRouterState state) =>
          const ComboAssessmentConfigPage(),
    ),
    // Task Settings
    GoRoute(
      path: '/task_settings',
      builder: (BuildContext context, GoRouterState state) =>
          const TaskSettings(),
    ),
    // 本地测评数据管理
    GoRoute(
      path: '/session_data_manager',
      builder: (BuildContext context, GoRouterState state) =>
          const SessionDataManagerPage(),
    ),
    // 云端下载数据 → App 同款 PDF（电脑批量）
    GoRoute(
      path: '/cloud_batch_report',
      builder: (BuildContext context, GoRouterState state) =>
          const CloudBatchReportPage(),
    ),
    // 测评总控台
    GoRoute(
      path: '/admin_dashboard',
      builder: (BuildContext context, GoRouterState state) =>
          const AdminDashboardApp(),
    ),
    // Stroop 色词干扰
    GoRoute(
      path: '/stroop',
      builder: (BuildContext context, GoRouterState state) =>
          const StroopPage(),
    ),
    GoRoute(
      path: '/stroop_configuration_view',
      builder: (BuildContext context, GoRouterState state) =>
          const StroopPage(),
    ),
    GoRoute(
      path: '/stroop_tutorial_view',
      builder: (BuildContext context, GoRouterState state) {
        final config = state.extra as StroopTaskConfig?;
        return StroopTutorialView(config: config ?? StroopTaskConfig());
      },
    ),
    GoRoute(
      path: '/stroop_rpt_debug',
      builder: (BuildContext context, GoRouterState state) =>
          const StroopReportDebugView(),
    ),
    GoRoute(
      path: '/stroop_rpt_debug_noise',
      builder: (BuildContext context, GoRouterState state) =>
          const StroopReportDebugView(),
    ),
    GoRoute(
      path: '/stroop_rpt_debug_real',
      builder: (BuildContext context, GoRouterState state) =>
          const StroopReportDebugView(),
    ),
    // RVP 数字哨兵
    GoRoute(
      path: '/rvp',
      builder: (BuildContext context, GoRouterState state) => const RvpPage(),
    ),
    GoRoute(
      path: '/rvp_configuration_view',
      builder: (BuildContext context, GoRouterState state) => const RvpPage(),
    ),
    GoRoute(
      path: '/rvp_tutorial_view',
      builder: (BuildContext context, GoRouterState state) {
        final config = state.extra as RvpTaskConfig?;
        return RvpTutorialView(config: config ?? RvpTaskConfig());
      },
    ),
    // Flanker 箭头冲突
    GoRoute(
      path: '/flanker',
      builder: (BuildContext context, GoRouterState state) =>
          const FlankerPage(),
    ),
    GoRoute(
      path: '/flanker_configuration_view',
      builder: (BuildContext context, GoRouterState state) =>
          const FlankerPage(),
    ),
    GoRoute(
      path: '/flanker_tutorial_view',
      builder: (BuildContext context, GoRouterState state) {
        final config = state.extra as FlankerTaskConfig?;
        return FlankerTutorialView(config: config ?? FlankerTaskConfig());
      },
    ),
    // DMS 延迟匹配样本
    GoRoute(
      path: '/dms',
      builder: (BuildContext context, GoRouterState state) => const DmsPage(),
    ),
    GoRoute(
      path: '/dms_configuration_view',
      builder: (BuildContext context, GoRouterState state) => const DmsPage(),
    ),
    GoRoute(
      path: '/dms_tutorial_view',
      builder: (BuildContext context, GoRouterState state) {
        final config = state.extra as DmsTaskConfig?;
        return DmsTutorialView(config: config ?? DmsTaskConfig());
      },
    ),
    // PAL 配对联结学习（替代旧 card）
    GoRoute(
      path: '/pal',
      builder: (BuildContext context, GoRouterState state) => const PalPage(),
    ),
    GoRoute(
      path: '/pal_configuration_view',
      builder: (BuildContext context, GoRouterState state) => const PalPage(),
    ),
    GoRoute(
      path: '/pal_tutorial_view',
      builder: (BuildContext context, GoRouterState state) {
        final config = state.extra as PalTaskConfig?;
        return PalTutorialView(config: config ?? PalTaskConfig());
      },
    ),
    GoRoute(
      path: '/card',
      redirect: (_, __) => '/pal_configuration_view',
    ),
    GoRoute(
      path: '/card_instruction_page',
      builder: (BuildContext context, GoRouterState state) {
        final config = state.extra is PalTaskConfig
            ? state.extra as PalTaskConfig
            : PalTaskConfig();
        return PalTutorialView(config: config);
      },
    ),
    // Dot-Probe
    GoRoute(
      path: '/dot_probe',
      builder: (BuildContext context, GoRouterState state) =>
          const DotProbePage(),
    ),
    GoRoute(
      path: '/dot_probe_configuration_view',
      builder: (BuildContext context, GoRouterState state) =>
          const DotProbePage(),
    ),
    GoRoute(
      path: '/dotprobe_tutorial_view',
      builder: (BuildContext context, GoRouterState state) {
        final config = state.extra as DotProbeTaskConfig?;
        return DotProbeTutorialView(config: config ?? DotProbeTaskConfig());
      },
    ),
    GoRoute(
      path: '/dot_probe_instruction_page',
      builder: (BuildContext context, GoRouterState state) {
        final config = state.extra as DotProbeTaskConfig?;
        return DotProbeTutorialView(config: config ?? DotProbeTaskConfig());
      },
    ),
    // TMT
    GoRoute(
      path: '/tmt',
      builder: (BuildContext context, GoRouterState state) => const TmtPage(),
    ),
    GoRoute(
      path: '/tmt_configuration_view',
      builder: (BuildContext context, GoRouterState state) => const TmtPage(),
    ),
    GoRoute(
      path: '/tmt_tutorial_view',
      builder: (BuildContext context, GoRouterState state) {
        final config = state.extra as TmtTaskConfig?;
        return TmtTutorialView(config: config ?? TmtTaskConfig());
      },
    ),
    GoRoute(
      path: '/tmt_instruction_page',
      builder: (BuildContext context, GoRouterState state) {
        final config = state.extra as TmtTaskConfig?;
        return TmtTutorialView(config: config ?? TmtTaskConfig());
      },
    ),
    // IGT
    GoRoute(
      path: '/igt',
      builder: (BuildContext context, GoRouterState state) => const IgtPage(),
    ),
    GoRoute(
      path: '/igt_configuration_view',
      builder: (BuildContext context, GoRouterState state) => const IgtPage(),
    ),
    GoRoute(
      path: '/igt_tutorial_view',
      builder: (BuildContext context, GoRouterState state) {
        final config = state.extra as IgtTaskConfig?;
        return IgtTutorialView(config: config ?? IgtTaskConfig());
      },
    ),
    GoRoute(
      path: '/igt_instruction_page',
      builder: (BuildContext context, GoRouterState state) {
        final config = state.extra as IgtTaskConfig?;
        return IgtTutorialView(config: config ?? IgtTaskConfig());
      },
    ),
    // Go/No-Go
    GoRoute(
      path: '/gonogo',
      builder: (BuildContext context, GoRouterState state) =>
          const GonogoPage(),
    ),
    GoRoute(
      path: '/gonogo_configuration_view',
      builder: (BuildContext context, GoRouterState state) =>
          const GonogoPage(),
    ),
    GoRoute(
      path: '/gonogo_tutorial_view',
      builder: (BuildContext context, GoRouterState state) {
        final config = state.extra as GonogoTaskConfig?;
        return GonogoTutorialView(config: config ?? GonogoTaskConfig());
      },
    ),
    GoRoute(
      path: '/gonogo_rpt_debug',
      builder: (BuildContext context, GoRouterState state) =>
          const GonogoReportDebugView(),
    ),
    GoRoute(
      path: '/flanker_rpt_debug',
      builder: (BuildContext context, GoRouterState state) =>
          const FlankerReportDebugView(),
    ),
    GoRoute(
      path: '/sst_rpt_debug',
      builder: (BuildContext context, GoRouterState state) =>
          const SstReportDebugView(),
    ),
    GoRoute(
      path: '/nback_rpt_debug',
      builder: (BuildContext context, GoRouterState state) =>
          const NbackReportDebugView(),
    ),
    GoRoute(
      path: '/dms_rpt_debug',
      builder: (BuildContext context, GoRouterState state) =>
          const DmsReportDebugView(),
    ),
    GoRoute(
      path: '/rvp_rpt_debug',
      builder: (BuildContext context, GoRouterState state) =>
          const RvpReportDebugView(),
    ),
    GoRoute(
      path: '/dotprobe_rpt_debug',
      builder: (BuildContext context, GoRouterState state) =>
          const DotProbeReportDebugView(),
    ),
    GoRoute(
      path: '/pal_rpt_debug',
      builder: (BuildContext context, GoRouterState state) =>
          const PalReportDebugView(),
    ),
    GoRoute(
      path: '/rt_rpt_debug',
      builder: (BuildContext context, GoRouterState state) =>
          const RtReportDebugView(),
    ),
    GoRoute(
      path: '/wcst_rpt_debug',
      builder: (BuildContext context, GoRouterState state) =>
          const WcstReportDebugView(),
    ),
    GoRoute(
      path: '/swm_rpt_debug',
      builder: (BuildContext context, GoRouterState state) =>
          const SwmReportDebugView(),
    ),
    GoRoute(
      path: '/mot_rpt_debug',
      builder: (BuildContext context, GoRouterState state) =>
          const MotReportDebugView(),
    ),
    GoRoute(
      path: '/tmt_rpt_debug',
      builder: (BuildContext context, GoRouterState state) =>
          const TmtReportDebugView(),
    ),
    GoRoute(
      path: '/soc_rpt_debug',
      builder: (BuildContext context, GoRouterState state) =>
          const SocReportDebugView(),
    ),
    GoRoute(
      path: '/igt_rpt_debug',
      builder: (BuildContext context, GoRouterState state) =>
          const IgtReportDebugView(),
    ),
    GoRoute(
      path: '/cgt_rpt_debug',
      builder: (BuildContext context, GoRouterState state) =>
          const CgtReportDebugView(),
    ),
    GoRoute(
      path: '/raven_rpt_debug',
      builder: (BuildContext context, GoRouterState state) =>
          const RavenReportDebugView(),
    ),
    GoRoute(
      path: '/motor_rpt_debug',
      builder: (BuildContext context, GoRouterState state) =>
          const MotorReportDebugView(),
    ),
    // N-back 工作记忆
    GoRoute(
      path: '/nback',
      builder: (BuildContext context, GoRouterState state) => const NbackPage(),
    ),
    GoRoute(
      path: '/nback_configuration_view',
      builder: (BuildContext context, GoRouterState state) => const NbackPage(),
    ),
    GoRoute(
      path: '/nback_tutorial_view',
      builder: (BuildContext context, GoRouterState state) {
        final config = state.extra as NbackTaskConfig?;
        return NbackTutorialView(config: config ?? NbackTaskConfig());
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

        final FertPageConfig config = FertPageConfig();
        config.maxDuration = parameter['maxDuration'] as int? ?? 120;
        config.maxTrials = parameter['maxTrials'] as int? ?? 20;
        config.isAdaptive = parameter['isAdaptive'] as bool? ?? true;
        config.startLevel = parameter['startLevel'] as int? ?? 3;
        config.difficultyFactor =
            (parameter['difficultyFactor'] as num?)?.toDouble() ?? 0.5;
        final usePresetLevel = parameter['usePresetLevel'] as bool? ?? true;

        if (usePresetLevel) {
          config.difficultyFactor = (config.startLevel - 1) / 4.0;
        }

        return FertInstructionPage(config: config);
      },
    ),
    // WCST
    GoRoute(
      path: '/wcst',
      builder: (BuildContext context, GoRouterState state) => const WcstPage(),
    ),
    GoRoute(
      path: '/wcst_configuration_view',
      builder: (BuildContext context, GoRouterState state) => const WcstPage(),
    ),
    GoRoute(
      path: '/wcst_tutorial_view',
      builder: (BuildContext context, GoRouterState state) {
        final config = state.extra as WcstTaskConfig?;
        return WcstTutorialView(config: config ?? WcstTaskConfig());
      },
    ),
    GoRoute(
      path: '/wcst_instruction_page',
      builder: (BuildContext context, GoRouterState state) {
        final config = state.extra as WcstTaskConfig?;
        return WcstTutorialView(config: config ?? WcstTaskConfig());
      },
    ),
    // SST (Stop Signal Task)
    GoRoute(
      path: '/sst',
      builder: (BuildContext context, GoRouterState state) => const SSTPage(),
    ),
    GoRoute(
      path: '/sst_configuration_view',
      builder: (BuildContext context, GoRouterState state) => const SSTPage(),
    ),
    GoRoute(
      path: '/sst_tutorial_view',
      builder: (BuildContext context, GoRouterState state) {
        final config = state.extra as SSTTaskConfig?;
        // 如果没传参数（比如直接搜路径进入），给一个默认配置防止崩溃
        return SSTTutorialView(config: config ?? SSTTaskConfig());
      },
    ),
    // 关节恐惧图片任务
    GoRoute(
      path: '/fear_image',
      builder: (BuildContext context, GoRouterState state) =>
          const FearImagePage(),
    ),
    // EEG 基线 / 眼动标定
    GoRoute(
      path: '/eeg_eyes_closed_view',
      builder: (BuildContext context, GoRouterState state) =>
          const EegEyesClosedPage(),
    ),
    GoRoute(
      path: '/eeg_eyes_open_view',
      builder: (BuildContext context, GoRouterState state) =>
          const EegEyesOpenPage(),
    ),
    GoRoute(
      path: '/eeg_corner_saccade_view',
      builder: (BuildContext context, GoRouterState state) =>
          const EegCornerSaccadePage(),
    ),
    GoRoute(
      path: '/eog_calib_view',
      builder: (BuildContext context, GoRouterState state) =>
          const EogCalibPage(),
    ),
    GoRoute(
      path: '/eeg_calib_view',
      builder: (BuildContext context, GoRouterState state) =>
          const PersonalEegCalibPage(),
    ),
    GoRoute(
      path: '/personal_eeg_calib_view',
      builder: (BuildContext context, GoRouterState state) =>
          const PersonalEegCalibPage(),
    ),
    GoRoute(
      path: '/eeg_record_view',
      builder: (BuildContext context, GoRouterState state) =>
          const EegRecordPage(),
    ),
    // SWM 空间工作记忆
    GoRoute(
      path: '/swm',
      builder: (BuildContext context, GoRouterState state) => const SwmPage(),
    ),
    GoRoute(
      path: '/swm_configuration_view',
      builder: (BuildContext context, GoRouterState state) => const SwmPage(),
    ),
    GoRoute(
      path: '/swm_tutorial_view',
      builder: (BuildContext context, GoRouterState state) {
        final config = state.extra as SwmTaskConfig?;
        return SwmTutorialView(config: config ?? SwmTaskConfig());
      },
    ),
    // CGT 剑桥赌博
    GoRoute(
      path: '/cgt',
      builder: (BuildContext context, GoRouterState state) => const CgtPage(),
    ),
    GoRoute(
      path: '/cgt_configuration_view',
      builder: (BuildContext context, GoRouterState state) => const CgtPage(),
    ),
    GoRoute(
      path: '/cgt_tutorial_view',
      builder: (BuildContext context, GoRouterState state) {
        final config = state.extra as CgtTaskConfig?;
        return CgtTutorialView(config: config ?? CgtTaskConfig());
      },
    ),
    // RT 反应时间
    GoRoute(
      path: '/rt',
      builder: (BuildContext context, GoRouterState state) => const RtPage(),
    ),
    GoRoute(
      path: '/rt_configuration_view',
      builder: (BuildContext context, GoRouterState state) => const RtPage(),
    ),
    GoRoute(
      path: '/rt_tutorial_view',
      builder: (BuildContext context, GoRouterState state) {
        final config = state.extra as RtTaskConfig?;
        return RtTutorialView(config: config ?? RtTaskConfig());
      },
    ),
    // Motor 运动控制
    GoRoute(
      path: '/motor',
      builder: (BuildContext context, GoRouterState state) => const MotorPage(),
    ),
    GoRoute(
      path: '/motor_configuration_view',
      builder: (BuildContext context, GoRouterState state) => const MotorPage(),
    ),
    GoRoute(
      path: '/motor_tutorial_view',
      builder: (BuildContext context, GoRouterState state) {
        final config = state.extra as MotorTaskConfig?;
        return MotorTutorialView(config: config ?? MotorTaskConfig());
      },
    ),
    // SOC 剑桥袜袋
    GoRoute(
      path: '/soc',
      builder: (BuildContext context, GoRouterState state) => const SocPage(),
    ),
    GoRoute(
      path: '/soc_configuration_view',
      builder: (BuildContext context, GoRouterState state) => const SocPage(),
    ),
    GoRoute(
      path: '/soc_tutorial_view',
      builder: (BuildContext context, GoRouterState state) {
        final config = state.extra as SocTaskConfig?;
        return SocTutorialView(config: config ?? SocTaskConfig());
      },
    ),
    // Raven 瑞文矩阵
    GoRoute(
      path: '/raven',
      builder: (BuildContext context, GoRouterState state) => const RavenPage(),
    ),
    GoRoute(
      path: '/raven_configuration_view',
      builder: (BuildContext context, GoRouterState state) => const RavenPage(),
    ),
    GoRoute(
      path: '/raven_tutorial_view',
      builder: (BuildContext context, GoRouterState state) {
        final config = state.extra as RavenTaskConfig?;
        return RavenTutorialView(config: config ?? RavenTaskConfig());
      },
    ),
    GoRoute(
      path: '/tutorial_view',
      redirect: (_, __) => '/nback_configuration_view',
    ),
    // MOT 多目标追踪
    GoRoute(
      path: '/mot',
      builder: (BuildContext context, GoRouterState state) => const MOTPage(),
    ),
    GoRoute(
      path: '/mot_configuration_view',
      builder: (BuildContext context, GoRouterState state) => const MOTPage(),
    ),
    GoRoute(
      path: '/mot_tutorial_view',
      builder: (BuildContext context, GoRouterState state) {
        final config = state.extra as MOTTaskConfig?;
        return MOTTutorialView(config: config ?? MOTTaskConfig());
      },
    ),
    // 拾光相册
    GoRoute(
      path: '/match',
      builder: (BuildContext context, GoRouterState state) => const MatchPage(),
    ),
    // 打地鼠
    GoRoute(
      path: '/mole',
      builder: (BuildContext context, GoRouterState state) => const MolePage(),
    ),
    // 拾光拼图
    GoRoute(
      path: '/puzzle',
      builder: (BuildContext context, GoRouterState state) =>
          const PuzzleGamePage(),
    ),
    // 九宫寻序
    GoRoute(
      path: '/schulte',
      builder: (BuildContext context, GoRouterState state) =>
          const SchulteGamePage(),
    ),
    // 数独
    GoRoute(
      path: '/sudou',
      builder: (BuildContext context, GoRouterState state) =>
          const SudokuGamePage(),
    ),
  ],
);
