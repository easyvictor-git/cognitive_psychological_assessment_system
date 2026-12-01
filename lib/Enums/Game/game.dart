import 'package:flutter/cupertino.dart';
import 'package:flutter/material.dart';

enum Game {
  stroop(
    code: 'stroop',
    title: 'Stroop 色词干扰',
    subTitle: '抑制控制 · 前额ERP',
    duration: 8,
    icon: Icons.palette,
    color: Color(0xFFEF4444), // red[400]
    route: '/stroop_configuration_view',
  ),
  goNoGo(
    code: 'gonogo',
    title: 'Go/No-Go 快速刹车',
    subTitle: '反应抑制',
    duration: 6,
    icon: Icons.traffic,
    color: Color(0xFFFF5722), // deepOrange
    route: '/gonogo_configuration_view',
  ),
  sst(
    code: 'sst',
    title: '停止信号 (SST)',
    subTitle: '冲动控制 · SSRT',
    duration: 8,
    icon: Icons.stop_circle,
    color: Color(0xFFF44336), // red
    route: '/sst_configuration_view',
  ),
  flanker(
    code: 'flanker',
    title: 'Flanker 干扰排除',
    subTitle: '冲突监控 · 前额ERP',
    duration: 8,
    icon: Icons.compare_arrows,
    color: Color(0xFF1565C0), // blue[800]
    route: '/flanker_configuration_view',
  ),
  wcst(
    code: 'wcst',
    title: 'WCST 规则解码',
    subTitle: '认知灵活性',
    duration: 10,
    icon: Icons.category,
    color: Color(0xFF00897B), // teal
    route: '/wcst_configuration_view',
  ),
  nback(
    code: 'nback',
    title: 'N-back 工作记忆',
    subTitle: '负荷梯度 · 前额ERP',
    duration: 10,
    icon: Icons.layers,
    color: Color(0xFF3949AB), // indigo
    route: '/nback_configuration_view',
  ),
  swm(
    code: 'swm',
    title: 'SWM 空间寻宝',
    subTitle: '空间工作记忆',
    duration: 8,
    icon: Icons.grid_on,
    color: Color(0xFF33691E), // lightGreen[800]
    route: '/swm_configuration_view',
  ),
  pal(
    code: 'pal',
    title: 'PAL 图形位置记忆',
    subTitle: '视觉—空间联结学习',
    duration: 8,
    icon: Icons.grid_view,
    color: Color(0xFF2E7D32), // green[700]
    route: '/pal_configuration_view',
  ),
  dms(
    code: 'dms',
    title: 'DMS 图形记忆',
    subTitle: '延迟匹配',
    duration: 8,
    icon: Icons.photo_size_select_large,
    color: Color(0xFFAB47BC), // purple[400]
    route: '/dms_configuration_view',
  ),
  rvp(
    code: 'rvp',
    title: 'RVP 数字哨兵',
    subTitle: '持续注意 · 前额ERP',
    duration: 8,
    icon: Icons.speed,
    color: Color(0xFF00838F), // cyan[700]
    route: '/rvp_configuration_view',
  ),
  mot(
    code: 'mot',
    title: 'MOT 多目标追踪',
    subTitle: '动态注意·非运动筛查',
    duration: 12,
    icon: Icons.blur_circular,
    color: Color(0xFF5C6BC0), // indigo[400]
    route: '/mot_configuration_view',
  ),
  dotProbe(
    code: 'dot_probe',
    title: '点探测 Dot-Probe',
    subTitle: '注意偏向',
    duration: 6,
    icon: Icons.center_focus_strong,
    color: Color(0xFF1E88E5), // blue[600]
    route: '/dot_probe_configuration_view',
  ),
  tmt(
    code: 'tmt',
    title: 'TMT 连线任务',
    subTitle: '执行功能 / 切换',
    duration: 6,
    icon: Icons.gesture,
    color: Color(0xFF607D8B), // blueGrey
    route: '/tmt_configuration_view',
  ),
  igt(
    code: 'igt',
    title: 'IGT 爱荷华赌博',
    subTitle: '风险决策',
    duration: 8,
    icon: Icons.casino,
    color: Color(0xFFFF8F00), // amber[700]
    route: '/igt_configuration_view',
  ),
  cgt(
    code: 'cgt',
    title: 'CGT 剑桥赌博',
    subTitle: '奖赏决策',
    duration: 6,
    icon: Icons.attach_money,
    color: Color(0xFFE65100), // orange[800]
    route: '/cgt_configuration_view',
  ),
  rt(
    code: 'rt',
    title: 'RT 反应时间',
    subTitle: '警觉 / 基线校准',
    duration: 4,
    icon: Icons.timer,
    color: Color(0xFF616161), // grey[700]
    route: '/rt_configuration_view',
  ),
  motor(
    code: 'motor',
    title: 'Motor 运动筛查',
    subTitle: 'CANTAB 感觉运动基线',
    duration: 4,
    icon: Icons.touch_app,
    color: Color(0xFF795548), // brown
    route: '/motor_configuration_view',
  ),
  soc(
    code: 'soc',
    title: 'SOC 计划任务',
    subTitle: '汉诺塔式 · 计划能力',
    duration: 8,
    icon: Icons.extension,
    color: Color(0xFFEC407A), // pink[400]
    route: '/soc_configuration_view',
  ),
  raven(
    code: 'raven',
    title: 'Raven 瑞文矩阵',
    subTitle: '流体推理',
    duration: 10,
    icon: Icons.apps,
    color: Color(0xFF5E35B1), // deepPurple
    route: '/raven_configuration_view',
  ),
  fearImage(
    code: 'fear_image',
    title: '恐惧图片',
    subTitle: '踝/膝关节恐惧 · 被动浏览',
    duration: 5,
    icon: Icons.image_outlined,
    color: Color(0xFF00897B), // teal
    route: '/fear_image',
  ),
  eegEyesClosed(
    code: 'eeg_eyes_closed',
    title: '闭眼静息',
    subTitle: '闭眼 10s · 静息基线',
    duration: 1,
    icon: Icons.visibility_off,
    color: Color(0xFF607D8B), // blueGrey
    route: '/eeg_eyes_closed_view',
  ),
  eegEyesOpen(
    code: 'eeg_eyes_open',
    title: '睁眼静息',
    subTitle: '中央注视 · 眨眼',
    duration: 1,
    icon: Icons.remove_red_eye,
    color: Color(0xFF4FC3F7), // lightBlue
    route: '/eeg_eyes_open_view',
  ),
  eegCornerSaccade(
    code: 'eeg_corner_saccade',
    title: '四角眼动',
    subTitle: '顺时针注视 · 眼电',
    duration: 1,
    icon: Icons.open_in_full,
    color: Color(0xFF3949AB), // indigo
    route: '/eeg_corner_saccade_view',
  ),
  eogCalib(
    code: 'eog_calib',
    title: '眼电校准',
    subTitle: '闭眼/睁眼/眨眼/四角 · 约1分钟',
    duration: 1,
    icon: Icons.visibility,
    color: Color(0xFF455A64), // blueGrey dark
    route: '/eog_calib_view',
  ),
  eegRecord(
    code: 'eeg_record',
    title: '脑电采集',
    subTitle: '仅录制脑电 · 无任务刺激',
    duration: 1,
    icon: Icons.fiber_manual_record,
    color: Color(0xFFE53935), // red
    route: '/eeg_record_view',
  ),
  eegCalib(
    code: 'eeg_calib',
    title: '脑电校准',
    subTitle: '180秒 · 个体化诱发校准',
    duration: 3,
    icon: Icons.tune,
    color: Color(0xFF5E35B1), // deepPurple
    route: '/eeg_calib_view',
  ),
  ;

  final String code;
  // 标题
  final String title;
  // 次标题
  final String subTitle;
  // 图标
  final IconData icon;
  // 颜色
  final Color color;
  // 时长
  final int duration;
  // 路由
  final String route;

  const Game({
    required this.code,
    required this.title,
    required this.subTitle,
    required this.icon,
    required this.color,
    this.duration = 1,
    required this.route,
  });

  /// 生成与原有代码兼容的 List<Map<String, dynamic>> 数据
  static List<Map<String, dynamic>> toListMap() {
    return Game.values.map((game) {
      return {
        'title': game.title,
        'route': game.route,
        'sub': game.subTitle,
        'time': game.duration,
        'icon': game.icon,
        'color': game.color,
      };
    }).toList();
  }

  static Game? fromCode(String code) {
    Game? result;

    for (Game item in Game.values) {
      if (item.code== code) {
        result = item;
        break;
      }
    }

    return result;
  }

  static Game? fromFullCode(String fullCode) {
    return fromCode(fullCode.split('.').last);
  }

  @override
  String toString() {
    return 'Game.$code';
  }
}
