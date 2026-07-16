import 'package:flutter/material.dart';

enum Scale {
  phq9(
    code: 'phq_9',
    title: 'PHQ-9',
    subTitle: '抑郁症自评',
    icon: Icons.assignment,
    color: Colors.indigo,
    duration: 5,
  ),
  gad7(
    code: 'gad_7',
    title: 'GAD-7',
    subTitle: '焦虑症筛查',
    icon: Icons.waves,
    color: Colors.blueGrey,
    duration: 2,
  ),
  mmse(
    code: 'mmse',
    title: 'MMSE',
    subTitle: '精神状态检查',
    icon: Icons.psychology,
    color: Colors.teal,
    duration: 5,
  ),
  moca(
    code: 'moca',
    title: 'MoCA',
    subTitle: '蒙特利尔评估',
    icon: Icons.menu_book,
    color: Colors.deepPurple,
    duration: 10,
  ),
  mchat(
    code: 'm_chat',
    title: 'M-CHAT',
    subTitle: '婴幼儿孤独症',
    icon: Icons.child_friendly,
    color: Color(0xFFF06292),
    duration: 5,
  ),
  aq10(
    code: 'aq10',
    title: 'AQ10',
    subTitle: '孤独症谱系(简版)',
    icon: Icons.extension,
    color: Color(0xFFF57C00),
    duration: 2,
  ),
  aq50(
    code: 'aq50',
    title: 'AQ50',
    subTitle: '孤独症谱系(完整版)',
    icon: Icons.extension,
    color: Color(0xFFF9A825),
    duration: 10,
  ),
  ad8(
    code: 'ad8',
    title: 'AD8',
    subTitle: '早期痴呆',
    icon: Icons.hourglass_empty,
    color: Colors.brown,
    duration: 3,
  ),
  hamd(
    code: 'hamd',
    title: 'HAMD',
    subTitle: '汉密尔顿抑郁',
    icon: Icons.assignment_ind,
    color: Color(0xFF1976D2),
    duration: 15,
  ),
  hama(
    code: 'hama',
    title: 'HAMA',
    subTitle: '汉密尔顿焦虑',
    icon: Icons.warning_amber_rounded,
    color: Color(0xFFFF7043),
    duration: 15,
  ),
  dars(
    code: 'dars',
    title: 'DARS',
    subTitle: '快感缺失评定',
    icon: Icons.filter_hdr_rounded,
    color: Color(0xFF6E665F),
    duration: 5,
  ),
  panas(
    code: 'panas',
    title: 'PANAS',
    subTitle: '情感量表',
    icon: Icons.contrast,
    color: Color(0xFFAB47BC),
    duration: 5,
  ),
  qidsSr16(
    code: 'qids_sr16',
    title: 'QIDS-SR16',
    subTitle: '抑郁症状快速',
    icon: Icons.fact_check_outlined,
    color: Color(0xFF5C6BC0),
    duration: 5,
  ),
  sai(
    code: 's_ai',
    title: 'S-AI',
    subTitle: '焦虑敏感问卷',
    icon: Icons.timer_outlined,
    color: Color(0xFFEF5350),
    duration: 5,
  ),
  bisBas(
    code: 'bis_bas',
    title: 'BIS/BAS',
    subTitle: '行为抑制激活',
    icon: Icons.compare_arrows_rounded,
    color: Color(0xFF26A69A),
    duration: 5,
  ),
  // mauq(
  //   code: 'mauq',
  //   title: 'MAUQ',
  //   subTitle: '移动健康应用可用性',
  //   icon: Icons.phone_android,
  //   color: Color(0xFF7B1FA2),
  //   duration: 5,
  // ),
  ;

  final String code;
  final String title;
  final String subTitle;
  final IconData icon;
  final Color color;
  final int duration;

  const Scale({
    required this.code,
    required this.title,
    required this.subTitle,
    required this.icon,
    required this.color,
    this.duration = 1,
  });

  /// 生成与原有代码兼容的 List<Map<String, dynamic>> 数据
  static List<Map<String, dynamic>> toListMap() {
    return Scale.values.map((scale) {
      return {
        'code': scale.code,
        'title': scale.title,
        'sub': scale.subTitle,
        'icon': scale.icon,
        'color': scale.color,
        'duration': scale.duration,
      };
    }).toList();
  }

  /// 根据 code 查找枚举
  static Scale? fromCode(String code) {
    try {
      return Scale.values.firstWhere((e) => e.code == code);
    } catch (_) {
      return null;
    }
  }

  static Scale? fromFullCode(String fullCode) {
    return fromCode(fullCode.split('.').last);
  }

  @override
  String toString() {
    return 'Scale.$code';
  }
}
