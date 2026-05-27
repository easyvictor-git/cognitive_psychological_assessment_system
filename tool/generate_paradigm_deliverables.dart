// ignore_for_file: avoid_print
/// 批量生成：医生指南、Trial README 骨架、暑研最终范式说明、总索引补充块。
/// 用法：dart run tool/generate_paradigm_deliverables.dart
import 'dart:io';

void main() {
  final root = Directory.current;
  final docs = Directory('${root.path}/docs');
  final shuYan = Directory(r'D:\暑研分夹\范式调研\最终集合');
  if (!shuYan.existsSync()) {
    print('暑研目录不存在，仅写入 docs/');
  }

  for (final p in _paradigms) {
    _writeClinician(docs, p);
    _writeTrialIfMissing(docs, p);
    if (shuYan.existsSync()) {
      _writeFinalSpec(shuYan, p);
    }
  }
  _writeMasterReadme(docs);
  print('Done: ${_paradigms.length} paradigms × clinician + trial + 最终说明');
  print('Master: docs/PARADIGMS_MASTER_README.md');
}

class _P {
  final String id;
  final String nameEn;
  final String nameZh;
  final String construct;
  final String cGroupSummary;
  final String erpAlign;
  final String erpPresetNote;
  final String route;

  const _P(
    this.id,
    this.nameEn,
    this.nameZh,
    this.construct,
    this.cGroupSummary,
    this.erpAlign,
    this.erpPresetNote,
    this.route,
  );

  String get upper => id.toUpperCase();
  String get fileStem => nameEn.replaceAll(' ', '_').replaceAll('/', '');
}

void _writeClinician(Directory docs, _P p) {
  final path = '${docs.path}/${p.upper}_CLINICIAN_GUIDE.md';
  File(path).writeAsStringSync('''# ${p.nameZh}（${p.nameEn}）— 临床 / 研究操作指南

> **读者**：医生、实验员  
> **年龄组**：默认 **C 组（18–35 岁）**；其他年龄组见 \`范式可调参数全年龄组推荐值.txt\` / \`范式参数表.xlsx\`  
> **技术文档**：[${p.upper}_TRIAL_README.md](${p.upper}_TRIAL_README.md) · 总索引 [PARADIGMS_MASTER_README.md](PARADIGMS_MASTER_README.md)

---

## 1. 测量什么

${p.construct}

## 2. C 组推荐配置（行为学标准）

${p.cGroupSummary}

配置入口：\`${p.route}\` → 选择预设 **「行为学标准(C组)」** 或对照上表微调。

## 3. 前额 5 导 ERP 预设

${p.erpPresetNote}

| 项 | 说明 |
|----|------|
| 对齐点 | ${p.erpAlign} |
| 分析位置 | **离线**（App 不提取 ERP）；见 [EEG_TRIAL_ALIGNMENT_README.md](EEG_TRIAL_ALIGNMENT_README.md) |
| 与后部经典 ERP | 本设备为前额连续采集，**勿**按 N2pc/后部 P3 论文直接解读 |

## 4. 能否用于正式研究？

- **可以**，若：① 参数与文献/CANTAB 对照在方法中写明；② 正式试次无练习式反馈（除练习段）；③ EEG 为整段 Block 录制且行为 JSON 含 onset 字段。  
- **需谨慎**，若：大幅偏离 C 组（如 RVP 目标过密/过疏）— 须在论文「偏离说明」中记录。  
- 预设 **ERP前额探索** 为提高可叠加试次数，**不等同** 行为学常模。

## 5. 教患者怎么做（要点）

1. 平板约 50–60 cm，坐姿稳定，先连接 EEG。  
2. 配置页确认预设 → **下一步：说明** → 读完再 **开始测评**。  
3. 练习段可有错反馈；**正式段一般无逐试反馈**。  
4. 多 Block 时中间会休息，勿关闭 App；按提示继续下一 Block。

## 6. 数据位置

- 行为：\`${p.upper}_<姓名>_<sessionId>.json\` + 录制目录副本  
- EEG：同 session 录制文件夹内 CSV + \`paradigm_eeg_block.json\`

---

*生成日期：2026-05-22 · 参数来源：范式参数表.xlsx C 组*
''');
}

void _writeTrialIfMissing(Directory docs, _P p) {
  final path = '${docs.path}/${p.upper}_TRIAL_README.md';
  if (File(path).existsSync()) return;
  File(path).writeAsStringSync('''# ${p.nameZh} — Trial 技术文档

> **状态**：v0.1 可初步测试 · \`${p.id}_game.dart\`  
> **模板**：Block × 难度阶梯 — [PARADIGM_BUILD_GUIDE.md](PARADIGM_BUILD_GUIDE.md)

**代码**：\`lib/Pages/${p.id}_game.dart\`、\`${p.id}_task_config.dart\`、\`lib/Controller/${p.id}_behavior_controller.dart\`

## C 组默认

${p.cGroupSummary}

## 时间戳（待联调细化）

| 字段 | 含义 |
|------|------|
| \`stimulusOnset\` | 主刺激出现 |
| \`responseOnset\` | 反应 |
| \`trialEnd\` | 试次结束 |

## 预设

| 预设 | 用途 |
|------|------|
| 行为学标准(C组) | 文献对标 |
| ERP前额探索 | 前额 ERP，试次更密 |

## 自测清单

- [ ] Config → Tutorial → Game 跑通  
- [ ] Block 停录 / manifest  
- [ ] JSON onset 与 CSV 抽检  
''');
}

void _writeFinalSpec(Directory dir, _P p) {
  final path = '${dir.path}/${p.fileStem}_最终范式说明.md';
  File(path).writeAsStringSync('''# ${p.nameZh}（${p.nameEn}）— 最终范式说明

> **交付**：暑研 / 范式调研「最终集合」  
> **App**：\`${p.id}_game.dart\` · C 组默认  
> **更新**：2026-05-22

## 1. 定位

${p.construct}

## 2. C 组参数（Excel）

${p.cGroupSummary}

## 3. 与传统实验室差异（摘要）

| 维度 | 传统 | 本 App |
|------|------|--------|
| 设备 | PC + 键鼠 | 平板触屏 + 可选前额 5 导 EEG |
| 反馈 | 不一 | 练习可有；正式一般关闭 |
| 分析 | 当场/SPSS | App 行为汇总；ERP **离线** |

## 4. 前额 EEG（5 导）

- **对齐点**：${p.erpAlign}  
- **ERP 预设**：${p.erpPresetNote}  
- 与后部 N2pc/P3 文献区分见 [docs/PARADIGMS_MASTER_README.md](../../project/docs/PARADIGMS_MASTER_README.md)（项目内路径以实际仓库为准）

## 5. 医生操作

见项目 \`docs/${p.upper}_CLINICIAN_GUIDE.md\`。

---
*参数表：范式参数表.xlsx · C 组*
''');
}

void _writeMasterReadme(Directory docs) {
  final buf = StringBuffer('''
# 认知范式总手册（19 项 · C 组 · 前额 ERP）

> **读者**：医生、研究负责人、开发联调  
> **参数金标准**：\`D:\\暑研分夹\\范式调研\\最终集合\\范式参数表.xlsx\`  
> **单项技术文档**：\`docs/{ID}_TRIAL_README.md\`  
> **单项医生指南**：\`docs/{ID}_CLINICIAN_GUIDE.md\`  
> **暑研说明**：\`D:\\暑研分夹\\范式调研\\最终集合\\*_最终范式说明.md\`

---

## 1. 统一流程

1. 评估中心选范式 → \`*_configuration_view\`  
2. 预设：**行为学标准(C组)** 或 **ERP前额探索**  
3. 说明页 → 连接设备 → **开始测评**（Block 录制）  
4. 行为 JSON + EEG CSV 同文件夹；ERP 在 PC 离线叠加  

详见 [PARADIGM_BUILD_GUIDE.md](PARADIGM_BUILD_GUIDE.md)、[EEG_TRIAL_ALIGNMENT_README.md](EEG_TRIAL_ALIGNMENT_README.md)。

---

## 2. 范式索引（19）

| # | 范式 | 路由 | Trial | 医生指南 | 状态 |
|---|------|------|-------|----------|------|
''');

  var i = 1;
  for (final p in _paradigms) {
    buf.writeln(
        '| $i | ${p.nameZh} | `${p.route}` | [${p.upper}_TRIAL_README.md](${p.upper}_TRIAL_README.md) | [${p.upper}_CLINICIAN_GUIDE.md](${p.upper}_CLINICIAN_GUIDE.md) | 可初步测试 |');
    i++;
  }

  buf.writeln('''

---

## 3. 前额 5 导 ERP 对比总表

| 范式 | 主要对齐点 | 行为学预设要点 | ERP 预设差异（相对 C 组） |
|------|------------|----------------|---------------------------|
''');

  for (final p in _paradigms) {
    buf.writeln('| ${p.nameZh} | ${p.erpAlign} | ${p.cGroupSummary.split('\n').first} | ${p.erpPresetNote.split('\n').first} |');
  }

  buf.writeln('''

**说明**：本系统为 **前额连续 EEG**，不替代后部高密度 ERP 范式；成分解释宜结合 Theta/Alpha 功率、FRN/Pe 等前额相关指标，并在方法中写明电极布局。

---

## 4. 额外任务（不在 19 项）

- 恐惧图片 \`/fear_image\`  
- 情绪识别 \`/fert\`  

---

## 5. 回来后联调顺序建议

Flanker → N-back → Go/No-Go → Dot-Probe → PAL → 其余。

---

*生成：\`dart run tool/generate_paradigm_deliverables.dart\`*
''');

  File('${docs.path}/PARADIGMS_MASTER_README.md').writeAsStringSync(buf.toString());
}

const _paradigms = [
  _P('stroop', 'Stroop', '色词干扰', '抑制控制、冲突加工。', '4 色；不一致 50%；反应窗 1500 ms；梯度试次见配置。', '词 onset', '试次 ×1.2', '/stroop_configuration_view'),
  _P('gonogo', 'Go/No-Go', '快速刹车', '反应抑制；No-Go 25%。', '刺激 300 ms；ISI 700 ms；反应截止 500 ms。', 'Go/No-Go 刺激 onset', 'No-Go 比例不变，试次 +30%', '/gonogo_configuration_view'),
  _P('sst', 'Stop Signal', '停止信号', 'SSRT、冲动控制。', 'Go 75%；SSD 追踪；200 试 / 2 Block。', 'Go onset；Stop 信号 onset', '同 C 组，Block 2', '/sst_configuration_view'),
  _P('flanker', 'Flanker', '箭头冲突', '冲突监控、注意选择。', '中央箭头；不一致比例可调；反应窗 C 组。', '箭头阵列 onset', '试次 +25%', '/flanker_configuration_view'),
  _P('wcst', 'WCST', '威斯康星分类', '认知灵活性、定势。', '64 张；6 连续正确换规则；反馈 750 ms。', '反应卡片 onset', '试次同 C 组', '/wcst_configuration_view'),
  _P('nback', 'N-Back', '工作记忆', '工作记忆负荷、刷新。', '1→2→3-back 梯度；SOA/窗 C 组。', '字母 onset', '2-back 试次 +30%', '/nback_configuration_view'),
  _P('swm', 'SWM', '空间工作记忆', '空间记忆、搜索策略。', '箱数梯度；错误可重复。', '模式呈现 onset', '箱数阶梯 +1 级试次', '/swm_configuration_view'),
  _P('pal', 'PAL', '配对联结学习', '视觉联结学习、延迟回忆。', '配对 1→2→3→6→8；编码 3 s/框。', '编码/回忆 onset', '阶梯多 1 重复', '/pal_configuration_view'),
  _P('dms', 'DMS', '延迟匹配', '视觉记忆、延迟保持。', '延迟 0/4/12 s；相似度阶梯。', '样本/测试图 onset', '每延迟 +5 试', '/dms_configuration_view'),
  _P('rvp', 'RVP', '数字哨兵', '持续注意、低基率警觉。', 'SOA 1000 ms；每 30 数字 1 目标；420 数字/7 min。', '数字 onset；目标第三位', '每 10 数字 1 目标', '/rvp_configuration_view'),
  _P('mot', 'MOT', '多目标追踪', '动态注意容量。', '8 球；负荷 2→5；追踪 8 s。', 'cue / 运动 / 确认', '2→4 级，每级 +5 试', '/mot_configuration_view'),
  _P('dotprobe', 'Dot-Probe', '点探测', '情绪注意偏向。', '情绪-中性配对；探测点；SOA C 组。', '探测点 onset', '试次 +30%', '/dot_probe_configuration_view'),
  _P('tmt', 'TMT', '连线任务', '视觉搜索、切换。', 'A/B 或 B-A；限时 C 组。', '节点点击 onset', '节点数同 C 组', '/tmt_configuration_view'),
  _P('igt', 'IGT', '爱荷华赌博', '风险决策、学习。', '4 副牌；100 选；起始 \$2000。', '选牌 onset', '选择数 +20', '/igt_configuration_view'),
  _P('cgt', 'CGT', '剑桥赌博', '奖赏概率决策。', '红蓝盒；赌注比例 C 组。', '决策/结果 onset', '轮数 +25%', '/cgt_configuration_view'),
  _P('rt', 'RT', '反应时间', '警觉、心理物理基线。', '简单反应；随机 foreperiod。', '刺激 onset', '试次 80→120', '/rt_configuration_view'),
  _P('motor', 'Motor', '运动控制', '运动基线、点击精度。', '触屏点击目标；RT 分布。', '目标出现 onset', '试次 +30%', '/motor_configuration_view'),
  _P('soc', 'SOC', '剑桥袜袋', '计划、问题解决。', '球塔最少步；时限 C 组。', '问题呈现 onset', '问题数 +2', '/soc_configuration_view'),
  _P('raven', 'Raven', '瑞文矩阵', '流体推理（非 ERP 核心）。', '矩阵推理；逐级难度。', '矩阵 onset', '题量 +20%', '/raven_configuration_view'),
];
