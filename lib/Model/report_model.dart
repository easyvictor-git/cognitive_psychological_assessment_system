import 'dart:convert';
import 'dart:ui';
import 'package:flutter/material.dart';

class ReportModel {
  String id;
  String name;
  var totalScore;
  var maxScore;
  String type;
  String severityLevel;
  String updateTime;
  Color color;
  String desc;
  List<dynamic> questionScores;
  String AIDesc;

  ReportModel({
    required this.id,
    required this.name,
    required this.totalScore,
    required this.maxScore,
    required this.type,
    required this.severityLevel,
    required this.updateTime,
    required this.color,
    required this.desc,
    required this.questionScores,
    required this.AIDesc
  });

  factory ReportModel.fromJson(Map<String, dynamic> json) {
    return ReportModel(
      id: json['id'] ?? '',
      name: json['name'] ?? '',
      totalScore: json['totalScore'] ?? '',
      maxScore: json['maxScore'] ?? '',
      type: json['type'] ?? '',
      severityLevel: json['severityLevel'] ?? '',
      updateTime: json['updateTime'] ?? '',
      color: json['color'] is int ? Color(json['color']) : Colors.blue,
      desc: json['desc'] ?? '',
      questionScores : json['questionScores'] ?? [],
      AIDesc : json['AIDesc'] ?? ''
    );
  }

  Map<String, dynamic> toJson() {
    return {
      'id': id,
      'name': name,
      'totalScore': totalScore,
      'maxScore' : maxScore,
      'type': type,
      'severityLevel': severityLevel,
      'updateTime' : updateTime,
      'color' : color.value,
      'desc' : desc,
      'questionScores' : questionScores,
      'AIDesc' : AIDesc
    };
  }

  String toJsonString() {
    return jsonEncode(toJson());
  }

  // 浅拷贝方法
  ReportModel copyWith({
    String? id,
    String? name,
    var totalScore,
    var maxScore,
    String? type,
    String? severityLevel,
    String? updateTime,
    Color? color,
    String? desc,
    List<dynamic>? questionScores,
    String? AIDesc,
  }) {
    return ReportModel(
      id: id ?? this.id,
      name: name ?? this.name,
      totalScore: totalScore ?? this.totalScore,
      maxScore: maxScore ?? this.maxScore,
      type: type ?? this.type,
      severityLevel: severityLevel ?? this.severityLevel,
      updateTime : updateTime ?? this.updateTime,
      color : color ?? this.color,
      desc: desc ?? this.desc,
      questionScores : questionScores ?? this.questionScores,
      AIDesc : AIDesc ?? this.AIDesc
    );
  }
}