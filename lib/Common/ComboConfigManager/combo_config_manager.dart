import 'package:flutter/cupertino.dart';
import 'package:flutter_easyloading/flutter_easyloading.dart';
import 'package:flutter/foundation.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'dart:convert';
import 'package:flutter/material.dart';

import '../../Enums/Game/game.dart';
import '../../Enums/Scale/scale.dart';
import '../../Model/combo_config_model.dart';
import '../Utils/research_combo_protocols.dart';

/// 六院流程预览版是否出现在综合评估列表。
/// 调试构建默认打开，便于直接 `flutter run` 检查说明页和教学视频；发布构建
/// 默认隐藏。两者都可用 `SHOW_SIXTH_HOSPITAL_SPEED_TEST` 显式覆盖。
const bool kShowSixthHospitalSpeedTest = bool.fromEnvironment(
  'SHOW_SIXTH_HOSPITAL_SPEED_TEST',
  defaultValue: !kReleaseMode,
);

const String kSixthHospitalSpeedTestComboId = 'combo_sixth_hospital_speed_test';
const String kHighAltitudeAssessmentComboId = 'combo_high_altitude_battery';

class ComboConfigManager {
  static const String _comboListKey = 'combo_config_list';
  static const String _presetOperationalOverridesKey =
      'combo_preset_operational_overrides_v1';

  // 单例
  static final ComboConfigManager instance = ComboConfigManager._internal();
  factory ComboConfigManager() => instance;
  ComboConfigManager._internal();

  /// 获取所有组合配置（每次都从存储读取）
  Future<List<ComboSetupData>> getAllCombos() async {
    try {
      final prefs = await SharedPreferences.getInstance();
      final jsonString = prefs.getString(_comboListKey);

      if (jsonString != null && jsonString.isNotEmpty) {
        final List<dynamic> jsonList = jsonDecode(jsonString);
        final List<ComboSetupData> loadedCombos = [];

        for (var json in jsonList) {
          try {
            final combo = ComboSetupData.fromJson(json as Map<String, dynamic>);
            loadedCombos.add(combo);
          } catch (e) {
            debugPrint('解析组合配置失败: $e');
          }
        }

        if (loadedCombos.isNotEmpty) {
          final presets = _applyPresetOperationalOverrides(
            generateComboTests(),
            prefs.getString(_presetOperationalOverridesKey),
          );
          final byId = {for (final c in loadedCombos) c.id: c};
          for (final preset in presets) {
            final existing = byId[preset.id];
            if (existing == null || existing.isPreset) {
              byId[preset.id] = preset;
            }
          }
          final result = <ComboSetupData>[];
          final seen = <String>{};
          for (final p in presets) {
            result.add(byId[p.id]!);
            seen.add(p.id);
          }
          for (final c in loadedCombos) {
            if (!seen.contains(c.id)) {
              result.add(c);
              seen.add(c.id);
            }
          }
          debugPrint('从存储加载了 ${result.length} 个组合配置（已同步预设）');
          return _filterHiddenPresets(result);
        }
      }

      // 没有缓存，返回预设
      final presets = _applyPresetOperationalOverrides(
        generateComboTests(),
        prefs.getString(_presetOperationalOverridesKey),
      );
      debugPrint('使用预设组合，共 ${presets.length} 个');
      return _filterHiddenPresets(presets);
    } catch (e) {
      debugPrint('加载配置失败: $e');
      final prefs = await SharedPreferences.getInstance();
      return _filterHiddenPresets(_applyPresetOperationalOverrides(
        generateComboTests(),
        prefs.getString(_presetOperationalOverridesKey),
      ));
    }
  }

  /// 发布包隐藏速度测试版；旧缓存里若仍有该条目也一并滤掉。
  List<ComboSetupData> _filterHiddenPresets(List<ComboSetupData> combos) {
    if (kShowSixthHospitalSpeedTest) return combos;
    return combos
        .where((c) => c.id != kSixthHospitalSpeedTestComboId && !c.isSpeedTest)
        .toList();
  }

  /// 保存所有配置
  Future<void> saveAllCombos(List<ComboSetupData> combos) async {
    try {
      final prefs = await SharedPreferences.getInstance();
      final jsonList = combos.map((combo) => combo.toJson()).toList();
      await prefs.setString(_comboListKey, jsonEncode(jsonList));
      EasyLoading.showSuccess('保存成功');
    } catch (e) {
      EasyLoading.showError('保存失败');
      rethrow;
    }
  }

  /// 添加新组合
  Future<void> addCombo(ComboSetupData combo) async {
    final combos = await getAllCombos();
    combos.add(combo);
    await saveAllCombos(combos);
  }

  /// 删除组合（预设不可删除）
  Future<List<ComboSetupData>> deleteCombo(String id) async {
    final combos = await getAllCombos();
    final target = combos.firstWhere((c) => c.id == id);

    if (target.isPreset) {
      EasyLoading.showError('预设方案不可删除');
      return combos;
    }

    combos.removeWhere((c) => c.id == id);
    await saveAllCombos(combos);
    EasyLoading.showSuccess('删除成功');
    return combos;
  }

  /// 更新组合
  Future<void> updateCombo(ComboSetupData combo) async {
    if (combo.isPreset) {
      final prefs = await SharedPreferences.getInstance();
      final raw = prefs.getString(_presetOperationalOverridesKey);
      final overrides = raw == null || raw.isEmpty
          ? <String, dynamic>{}
          : Map<String, dynamic>.from(jsonDecode(raw) as Map);
      overrides[combo.id] = {
        'enableLeadOff': combo.enableLeadOff,
        'enablePersonalEegCalibration': combo.enablePersonalEegCalibration,
        'enablePostLeadOff': combo.enablePostLeadOff,
        'enableInterleavedLeadOff': combo.enableInterleavedLeadOff,
        'enableVideoRecording': combo.enableVideoRecording,
        'enableRestingCollection': combo.enableRestingCollection,
        'autoGenerateReport': combo.autoGenerateReport,
      };
      await prefs.setString(
        _presetOperationalOverridesKey,
        jsonEncode(overrides),
      );
      EasyLoading.showSuccess('运行设置已保存');
      return;
    }

    final combos = await getAllCombos();
    final index = combos.indexWhere((c) => c.id == combo.id);
    if (index != -1) {
      combos[index] = combo;
      await saveAllCombos(combos);
    } else {
      EasyLoading.showError('未找到要更新的方案');
    }
  }

  /// 创建新组合
  Future<ComboSetupData> createCombo({
    required String title,
    required String subtitle,
    required IconData icon,
    required Color color,
    required List<dynamic> items,
    bool enableLeadOff = false,
    bool enablePersonalEegCalibration = false,
    bool enablePostLeadOff = false,
    bool enableInterleavedLeadOff = false,
    bool enableVideoRecording = false,
    bool enableRestingCollection = false,
    bool autoGenerateReport = true,
  }) async {
    final combo = ComboSetupData(
      id: 'combo_${DateTime.now().millisecondsSinceEpoch}',
      title: title,
      subtitle: subtitle,
      icon: icon,
      color: color,
      items: items,
      enableLeadOff: enableLeadOff,
      enablePersonalEegCalibration: enablePersonalEegCalibration,
      enablePostLeadOff: enablePostLeadOff,
      enableInterleavedLeadOff: enableInterleavedLeadOff,
      enableVideoRecording: enableVideoRecording,
      enableRestingCollection: enableRestingCollection,
      autoGenerateReport: autoGenerateReport,
    );

    await addCombo(combo);
    return combo;
  }

  /// 重置为预设
  Future<void> resetToPresets() async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.remove(_presetOperationalOverridesKey);
    final presets = generateComboTests();
    await saveAllCombos(presets);
  }

  List<ComboSetupData> _applyPresetOperationalOverrides(
    List<ComboSetupData> presets,
    String? raw,
  ) {
    if (raw == null || raw.isEmpty) return presets;
    try {
      final decoded = Map<String, dynamic>.from(jsonDecode(raw) as Map);
      return presets.map((preset) {
        // 流程预览必须始终保持“零采集”，不能被历史运行设置重新打开
        // LeadOff、180 秒校准或摄像头。
        if (preset.isSpeedTest) return preset;
        final value = decoded[preset.id];
        if (value is! Map) return preset;
        final override = Map<String, dynamic>.from(value);
        return preset.copyWith(
          enableLeadOff:
              override['enableLeadOff'] as bool? ?? preset.enableLeadOff,
          enablePersonalEegCalibration:
              override['enablePersonalEegCalibration'] as bool? ??
                  preset.enablePersonalEegCalibration,
          enablePostLeadOff: override['enablePostLeadOff'] as bool? ??
              preset.enablePostLeadOff,
          enableInterleavedLeadOff:
              override['enableInterleavedLeadOff'] as bool? ??
                  preset.enableInterleavedLeadOff,
          enableVideoRecording: override['enableVideoRecording'] as bool? ??
              preset.enableVideoRecording,
          enableRestingCollection:
              override['enableRestingCollection'] as bool? ??
                  preset.enableRestingCollection,
          autoGenerateReport: override['autoGenerateReport'] as bool? ??
              preset.autoGenerateReport,
        );
      }).toList();
    } catch (e) {
      debugPrint('解析预设运行设置失败: $e');
      return presets;
    }
  }

  /// 生成预设组合
  List<ComboSetupData> generateComboTests() {
    final list = <ComboSetupData>[
      ComboSetupData(
        id: "combo_dep",
        title: "抑郁情绪综合评估",
        subtitle: "Depression Assessment",
        icon: CupertinoIcons.heart_circle_fill,
        color: const Color(0xFF5E5CE6), // Indigo
        enableLeadOff: true, // 默认开启阻抗检测
        enableRestingCollection: true, // 默认开启静息采集
        items: [
          Scale.phq9,
          Scale.gad7,
          Scale.aq10,
          Scale.hamd,
          Scale.hama,
          Scale.panas,
          Scale.qidsSr16,
          Scale.sai,
          Scale.bisBas
        ],
        isPreset: true,
      ),
      ComboSetupData(
        id: "combo_asd",
        title: "ASD 孤独症评估",
        subtitle: "Autism Spectrum Disorder",
        icon: CupertinoIcons.person_2_square_stack_fill,
        color: const Color(0xFF30B0C7), // Teal
        items: [Scale.mchat],
        isPreset: true,
      ),
      ComboSetupData(
        id: "combo_ad",
        title: "AD 认知障碍评估",
        subtitle: "Alzheimer's Disease",
        icon: CupertinoIcons.person_solid,
        color: const Color(0xFFFF9F0A), // Orange
        items: [Scale.mmse, Scale.moca],
        isPreset: true,
      ),
      ComboSetupData(
        id: "combo_stroop_nback_mot",
        title: "执行功能基础组合",
        subtitle: "Stroop · N-back · MOT · 基础版约12分钟 · 仅采集不出报告",
        icon: Icons.psychology,
        color: const Color(0xFF34C759), // Green
        items: [Game.stroop, Game.nback, Game.mot],
        enableLeadOff: false,
        enableRestingCollection: false,
        autoGenerateReport: false,
        skipParameterConfig: true,
        estimatedMinutes: 12,
        isPreset: true,
      ),
      ComboSetupData(
        id: "combo_sixth_hospital_battery",
        title: "六院认知测评",
        subtitle:
            "说明时首检阻抗+视频时复测+180秒校准 · 闭眼2分30秒→Go/No-Go→RVP→闭眼1分钟→CGT→WCST→N-back→闭眼2分30秒 · 正式任务约55分钟",
        icon: Icons.biotech,
        color: const Color(0xFF007AFF),
        items: [
          Game.eegEyesClosed,
          Game.goNoGo,
          Game.rvp,
          Game.eegEyesClosed,
          Game.cgt,
          Game.wcst,
          Game.nback,
          Game.eegEyesClosed,
        ],
        enableLeadOff: true,
        enablePersonalEegCalibration: true,
        enablePostLeadOff: false,
        enableInterleavedLeadOff: true,
        enableVideoRecording: false,
        enableRestingCollection: false,
        autoGenerateReport: false,
        skipParameterConfig: true,
        estimatedMinutes: 55,
        isPreset: true,
      ),
      ComboSetupData(
        id: kHighAltitudeAssessmentComboId,
        title: "高原测评",
        subtitle:
            "六院同款LeadOff+180秒脑电校准 · Go/No-Go→N-back→闭眼静息1分钟→RVP · 含教学视频约22分钟",
        icon: Icons.terrain,
        color: const Color(0xFF0F766E),
        items: [
          Game.goNoGo,
          Game.nback,
          Game.eegEyesClosed,
          Game.rvp,
        ],
        enableLeadOff: true,
        enablePersonalEegCalibration: true,
        enablePostLeadOff: false,
        enableInterleavedLeadOff: true,
        enableVideoRecording: false,
        enableRestingCollection: false,
        autoGenerateReport: false,
        skipParameterConfig: true,
        // displayDurationMinutes 会另加 3 分钟校准；19 + 3 = 约 22 分钟。
        estimatedMinutes: 19,
        isPreset: true,
      ),
      ComboSetupData(
        id: kMemoryDecisionAssessmentComboId,
        title: "记忆与决策脑电评估",
        subtitle: "LeadOff+180秒脑电校准 · 睁眼5分钟→闭眼5分钟→PAL→N-back→IGT · 含教学与切换约50分钟",
        icon: Icons.hub,
        color: const Color(0xFF6D28D9),
        items: [
          Game.eegEyesOpen,
          Game.eegEyesClosed,
          Game.pal,
          Game.nback,
          Game.igt,
        ],
        enableLeadOff: true,
        enablePersonalEegCalibration: true,
        enablePostLeadOff: false,
        enableInterleavedLeadOff: true,
        enableVideoRecording: false,
        enableRestingCollection: false,
        autoGenerateReport: false,
        skipParameterConfig: true,
        // displayDurationMinutes 会再加 3 分钟校准。
        estimatedMinutes: 47,
        isPreset: true,
      ),
      ComboSetupData(
        id: kRxwkBreastStudyComboId,
        title: "RXWK课题测试评估",
        subtitle:
            "LeadOff+180秒脑电校准 · PHQ-9→GAD-7→闭眼10秒→RT→乳腺专项点探测→N-back · 约27分钟",
        icon: Icons.health_and_safety,
        color: const Color(0xFFBE185D),
        items: [
          Scale.phq9,
          Scale.gad7,
          Game.eegEyesClosed,
          Game.rt,
          Game.dotProbe,
          Game.nback,
        ],
        enableLeadOff: true,
        enablePersonalEegCalibration: true,
        enablePostLeadOff: false,
        enableInterleavedLeadOff: true,
        enableVideoRecording: false,
        enableRestingCollection: false,
        autoGenerateReport: false,
        skipParameterConfig: true,
        // displayDurationMinutes 会再加 3 分钟校准。
        estimatedMinutes: 24,
        isPreset: true,
      ),
    ];

    // 定义始终保留；仅在 dart-define 打开时进入列表（发布包默认不展示）。
    if (kShowSixthHospitalSpeedTest) {
      list.add(ComboSetupData(
        id: kSixthHospitalSpeedTestComboId,
        title: "六院认知测评速度版",
        subtitle: "仅预览正式组合的说明页和教学视频 · 不连接设备、不做阻抗/180秒校准/闭眼静息、不启动范式、不保存实验数据",
        icon: Icons.bolt,
        color: const Color(0xFFFF9500),
        items: [
          Game.goNoGo,
          Game.rvp,
          Game.cgt,
          Game.wcst,
          Game.nback,
        ],
        enableLeadOff: false,
        enablePersonalEegCalibration: false,
        enablePostLeadOff: false,
        enableInterleavedLeadOff: false,
        enableVideoRecording: false,
        enableRestingCollection: false,
        autoGenerateReport: false,
        skipParameterConfig: true,
        isSpeedTest: true,
        estimatedMinutes: 8,
        isPreset: true,
      ));
    }
    return list;
  }
}
