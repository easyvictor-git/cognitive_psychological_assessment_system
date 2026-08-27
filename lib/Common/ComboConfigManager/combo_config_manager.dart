import 'package:flutter/cupertino.dart';
import 'package:flutter_easyloading/flutter_easyloading.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'dart:convert';
import 'package:flutter/material.dart';

import '../../Enums/Game/game.dart';
import '../../Enums/Scale/scale.dart';
import '../../Model/combo_config_model.dart';

class ComboConfigManager {
  static const String _comboListKey = 'combo_config_list';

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
          final presets = generateComboTests();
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
          return result;
        }
      }

      // 没有缓存，返回预设
      final presets = generateComboTests();
      debugPrint('使用预设组合，共 ${presets.length} 个');
      return presets;

    } catch (e) {
      debugPrint('加载配置失败: $e');
      return generateComboTests();
    }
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
      EasyLoading.showError('预设方案不可编辑');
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
      enableRestingCollection: enableRestingCollection,
      autoGenerateReport: autoGenerateReport,
    );

    await addCombo(combo);
    return combo;
  }

  /// 重置为预设
  Future<void> resetToPresets() async {
    final presets = generateComboTests();
    await saveAllCombos(presets);
  }

  /// 生成预设组合
  List<ComboSetupData> generateComboTests() {
    return [
      ComboSetupData(
        id: "combo_dep",
        title: "抑郁情绪综合评估",
        subtitle: "Depression Assessment",
        icon: CupertinoIcons.heart_circle_fill,
        color: const Color(0xFF5E5CE6), // Indigo
        enableLeadOff: true,              // 默认开启阻抗检测
        enableRestingCollection: true,    // 默认开启静息采集
        items: [Scale.phq9, Scale.gad7, Scale.aq10, Scale.hamd, Scale.hama, Scale.panas, Scale.qidsSr16, Scale.sai, Scale.bisBas],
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
        title: "六院认知测试",
        subtitle:
            "Go/No-Go→Stroop→RVP→闭眼45s→CGT→闭眼45s→N-back→SWM→MOT · 约50分钟 · 含教学视频",
        icon: Icons.biotech,
        color: const Color(0xFF007AFF),
        items: [
          Game.goNoGo,
          Game.stroop,
          Game.rvp,
          Game.eegEyesClosed,
          Game.cgt,
          Game.eegEyesClosed,
          Game.nback,
          Game.swm,
          Game.mot,
        ],
        enableLeadOff: false,
        enableRestingCollection: false,
        autoGenerateReport: false,
        skipParameterConfig: true,
        estimatedMinutes: 50,
        isPreset: true,
      ),
    ];
  }
}
