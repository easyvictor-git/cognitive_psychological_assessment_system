import 'dart:convert';

import 'package:cognitive_psychological_assessment_system/Components/IconColorPickerDialog/icon_color_picker_dialog.dart';
import 'package:flutter/material.dart';

import '../Enums/Game/game.dart';
import '../Enums/Scale/scale.dart';

class ComboSetupData {
  final String id;
  String title;
  String subtitle;
  IconData icon;
  Color color;

  // 测评项目 - 混合存储 Scale 和 Game 枚举
  List<dynamic> items;

  bool enableLeadOff;

  /// 组合开始后、正式任务前运行 180 秒个体化脑电校准。
  bool enablePersonalEegCalibration;

  /// 全部任务结束后再次运行阻抗检测，用于记录电极状态漂移。
  bool enablePostLeadOff;

  /// 在任务说明页启动阻抗检测，并贯穿后续教学视频（同一趟，视频结束再卡关）。
  bool enableInterleavedLeadOff;

  /// 组合范式开录时是否同步保存前置摄像头视频（仅本地）。
  bool enableVideoRecording;
  bool enableRestingCollection;
  bool autoGenerateReport;
  bool isPreset;

  /// 跳过参数配置页，直接进入范式介绍 → 作答 → 存数据。
  bool skipParameterConfig;

  /// 六院流程预览：只浏览说明页和教学视频，不采集、不运行正式范式。
  ///
  /// 字段名保留 `isSpeedTest` 以兼容既有本地 JSON。
  bool isSpeedTest;

  /// 组合预估总时长（分钟）。为空时按各项目 duration 求和。
  int? estimatedMinutes;

  ComboSetupData({
    required this.id,
    required this.title,
    required this.subtitle,
    required this.icon,
    required this.color,
    required this.items,
    this.enableLeadOff = false,
    this.enablePersonalEegCalibration = false,
    this.enablePostLeadOff = false,
    this.enableInterleavedLeadOff = false,
    this.enableVideoRecording = false,
    this.enableRestingCollection = false,
    this.autoGenerateReport = true,
    this.isPreset = false,
    this.skipParameterConfig = false,
    this.isSpeedTest = false,
    this.estimatedMinutes,
  });

  int get displayDurationMinutes {
    final calibrationMinutes = enablePersonalEegCalibration ? 3 : 0;
    if (estimatedMinutes != null && estimatedMinutes! > 0) {
      return estimatedMinutes! + calibrationMinutes;
    }
    int total = 0;
    for (final item in items) {
      if (item is Scale) {
        total += item.duration;
      } else if (item is Game) {
        total += item.duration;
      }
    }
    return total + calibrationMinutes;
  }

  // ========== JSON 序列化（只存枚举名） ==========

  /// 转换为 JSON
  Map<String, dynamic> toJson() {
    return {
      'id': id,
      'title': title,
      'subtitle': subtitle,
      'iconName': IconMapper.toName(icon),
      'color': color.value,
      // 只存枚举名
      'items': items
          .map((item) {
            if (item is Scale) {
              return 'Scale.${item.code}';
            } else if (item is Game) {
              return 'Game.${item.code}';
            }
            return null;
          })
          .where((e) => e != null)
          .toList(),
      'enableLeadOff': enableLeadOff,
      'enablePersonalEegCalibration': enablePersonalEegCalibration,
      'enablePostLeadOff': enablePostLeadOff,
      'enableInterleavedLeadOff': enableInterleavedLeadOff,
      'enableVideoRecording': enableVideoRecording,
      'enableRestingCollection': enableRestingCollection,
      'autoGenerateReport': autoGenerateReport,
      'isPreset': isPreset,
      'skipParameterConfig': skipParameterConfig,
      'isSpeedTest': isSpeedTest,
      'estimatedMinutes': estimatedMinutes,
    };
  }

  /// 从 JSON 创建
  factory ComboSetupData.fromJson(Map<String, dynamic> json) {
    final itemsList = <dynamic>[];
    final itemsData = json['items'] as List<dynamic>? ?? [];

    for (var itemStr in itemsData) {
      final str = itemStr as String;
      if (str.startsWith('Scale.')) {
        final code = str.substring(6);
        final scale = Scale.values.firstWhere(
          (s) => s.code == code,
          orElse: () => throw ArgumentError('未找到量表: $code'),
        );
        itemsList.add(scale);
      } else if (str.startsWith('Game.')) {
        final code = str.substring(5);
        final game = Game.values.firstWhere(
          (g) => g.code == code,
          orElse: () => throw ArgumentError('未找到游戏: $code'),
        );
        itemsList.add(game);
      }
    }

    return ComboSetupData(
      id: json['id'] as String,
      title: json['title'] as String,
      subtitle: json['subtitle'] as String? ?? '',
      icon: IconMapper.fromName(json['iconName']),
      color: Color(json['color'] as int),
      items: itemsList,
      enableLeadOff: json['enableLeadOff'] as bool? ?? false,
      enablePersonalEegCalibration:
          json['enablePersonalEegCalibration'] as bool? ?? false,
      enablePostLeadOff: json['enablePostLeadOff'] as bool? ?? false,
      enableInterleavedLeadOff:
          json['enableInterleavedLeadOff'] as bool? ?? false,
      enableVideoRecording: json['enableVideoRecording'] as bool? ?? false,
      enableRestingCollection:
          json['enableRestingCollection'] as bool? ?? false,
      autoGenerateReport: json['autoGenerateReport'] as bool? ?? true,
      isPreset: json['isPreset'] as bool? ?? false,
      skipParameterConfig: json['skipParameterConfig'] as bool? ?? false,
      isSpeedTest: json['isSpeedTest'] as bool? ?? false,
      estimatedMinutes: json['estimatedMinutes'] as int?,
    );
  }

  /// 转换为 JSON 字符串
  String toJsonString() {
    return jsonEncode(toJson());
  }

  /// 从 JSON 字符串创建
  factory ComboSetupData.fromJsonString(String jsonString) {
    final json = jsonDecode(jsonString) as Map<String, dynamic>;
    return ComboSetupData.fromJson(json);
  }

  // ========== 工具方法 ==========

  /// 获取所有 Scale 类型的项目
  List<Scale> get scales => items.whereType<Scale>().toList();

  /// 获取所有 Game 类型的项目
  List<Game> get games => items.whereType<Game>().toList();

  /// 创建当前对象的深拷贝副本
  ComboSetupData copy() {
    return ComboSetupData(
      id: id, // 通常克隆时保留相同ID，如果需要生成新ID可以在这里修改
      title: title,
      subtitle: subtitle,
      icon: icon, // IconData 是不可变对象，可以直接引用
      color: color, // Color 是不可变对象，可以直接引用
      items: List.from(items), // 创建新列表，但元素本身是不可变枚举，所以是深拷贝
      enableLeadOff: enableLeadOff,
      enablePersonalEegCalibration: enablePersonalEegCalibration,
      enablePostLeadOff: enablePostLeadOff,
      enableInterleavedLeadOff: enableInterleavedLeadOff,
      enableVideoRecording: enableVideoRecording,
      enableRestingCollection: enableRestingCollection,
      autoGenerateReport: autoGenerateReport,
      isPreset: isPreset,
      skipParameterConfig: skipParameterConfig,
      isSpeedTest: isSpeedTest,
      estimatedMinutes: estimatedMinutes,
    );
  }

  /// 创建当前对象的深拷贝副本，并允许覆盖特定字段
  ComboSetupData copyWith({
    String? id,
    String? title,
    String? subtitle,
    IconData? icon,
    Color? color,
    List<dynamic>? items,
    bool? enableLeadOff,
    bool? enablePersonalEegCalibration,
    bool? enablePostLeadOff,
    bool? enableInterleavedLeadOff,
    bool? enableVideoRecording,
    bool? enableRestingCollection,
    bool? autoGenerateReport,
    bool? isPreset,
    bool? skipParameterConfig,
    bool? isSpeedTest,
    int? estimatedMinutes,
  }) {
    return ComboSetupData(
      id: id ?? this.id,
      title: title ?? this.title,
      subtitle: subtitle ?? this.subtitle,
      icon: icon ?? this.icon,
      color: color ?? this.color,
      items: items != null ? List.from(items) : List.from(this.items),
      enableLeadOff: enableLeadOff ?? this.enableLeadOff,
      enablePersonalEegCalibration:
          enablePersonalEegCalibration ?? this.enablePersonalEegCalibration,
      enablePostLeadOff: enablePostLeadOff ?? this.enablePostLeadOff,
      enableInterleavedLeadOff:
          enableInterleavedLeadOff ?? this.enableInterleavedLeadOff,
      enableVideoRecording: enableVideoRecording ?? this.enableVideoRecording,
      enableRestingCollection:
          enableRestingCollection ?? this.enableRestingCollection,
      autoGenerateReport: autoGenerateReport ?? this.autoGenerateReport,
      isPreset: isPreset ?? this.isPreset,
      skipParameterConfig: skipParameterConfig ?? this.skipParameterConfig,
      isSpeedTest: isSpeedTest ?? this.isSpeedTest,
      estimatedMinutes: estimatedMinutes ?? this.estimatedMinutes,
    );
  }
}
