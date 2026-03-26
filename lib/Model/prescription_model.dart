import 'dart:convert';

class PrescriptionModel {
  String id;
  String num;
  String name;
  String startTime;
  String endTime;
  String scheduledStartTime;
  String scheduledEndTime;
  int scheduledDuration;
  String desc;
  List tasks;

  PrescriptionModel({
    required this.id,
    required this.num,
    required this.name,
    required this.startTime,
    required this.endTime,
    required this.scheduledStartTime,
    required this.scheduledDuration,
    required this.scheduledEndTime,
    required this.desc,
    required this.tasks,
  });

  factory PrescriptionModel.fromJson(Map<String, dynamic> json) {
    return PrescriptionModel(
      id: json['id'] ?? '',
      num: json['num'] ?? '',
      name: json['name'] ?? '',
      startTime: json['startTime'] ?? '',
      endTime: json['endTime'] ?? '',
      scheduledStartTime : json['scheduledStartTime'] ?? "",
      scheduledEndTime: json['scheduledEndTime'] ?? '',
      scheduledDuration : json['scheduledDuration'] ?? 30,
      desc: json['desc'] ?? '',
      tasks: json['tasks'] ?? ''
    );
  }

  Map<String, dynamic> toJson() {
    return {
      'id': id,
      'num' : num,
      'name': name,
      'startTime': startTime,
      'endTime': endTime,
      'scheduledStartTime' : scheduledStartTime,
      'scheduledEndTime' : scheduledEndTime,
      'scheduledDuration' : scheduledDuration,
      'desc': desc,
      'tasks' : tasks
    };
  }

  String toJsonString() {
    return jsonEncode(toJson());
  }

  // 浅拷贝方法
  PrescriptionModel copyWith({
    String? id,
    String? num,
    String? name,
    String? startTime,
    String? endTime,
    String? scheduledStartTime,
    String? scheduledEndTime,
    int? scheduledDuration,
    String? desc,
    List? tasks,
  }) {
    return PrescriptionModel(
      id: id ?? this.id,
      num: num ?? this.num,
      name: name ?? this.name,
      startTime: startTime ?? this.startTime,
      endTime: endTime ?? this.endTime,
      scheduledStartTime: scheduledStartTime ?? this.scheduledStartTime,
      scheduledEndTime: scheduledEndTime ?? this.scheduledEndTime,
      scheduledDuration: scheduledDuration ?? this.scheduledDuration,
      desc: desc ?? this.desc,
      tasks: tasks ?? this.tasks
    );
  }
}