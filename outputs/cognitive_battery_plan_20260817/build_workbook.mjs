import fs from "node:fs/promises";
import { SpreadsheetFile, Workbook } from "@oai/artifact-tool";

const outputDir = "C:/Users/ASUS/project/flutter/company/cognitive_psychological_assessment_system/outputs/cognitive_battery_plan_20260817";
const outputPath = `${outputDir}/认知功能测评范式分类与测评方案.xlsx`;

const colors = {
  navy: "#183B56", blue: "#2563EB", lightBlue: "#EAF2FF",
  lightCyan: "#ECFEFF", lightGreen: "#ECFDF5", lightAmber: "#FFF7ED",
  lightPurple: "#F5F3FF", lightSlate: "#F1F5F9", border: "#CBD5E1",
  text: "#172033", subtext: "#475569", white: "#FFFFFF",
};

const classificationRows = [
  [1, "执行功能", "冲突抑制", "Stroop", "色词干扰", "冲突控制、选择性注意、加工速度", "非常常见", "容易理解；有明确干扰效应", "核心能力范式", "1–4中优先推荐之一；适合基础版和医院短加测"],
  [2, "执行功能", "反应抑制", "Go/No-Go", "Go/No-Go", "预先抑制、动作选择、持续反应", "非常常见", "规则最直观", "核心能力范式", "常见且易解释；医院项目已经包含"],
  [3, "执行功能", "反应抑制", "Stop Signal Task (SST)", "停止信号任务", "已启动动作的取消、SSRT", "非常常见（研究）", "概念直观，但可靠SSRT需要足够试次", "扩展能力范式", "与Stroop最受偏好；不宜压成过短版本"],
  [4, "执行功能", "冲突监测", "Flanker", "Flanker任务", "干扰抑制、冲突监测、选择性注意", "常见", "操作简单；主观干扰可能较弱", "可替换范式", "不作为当前首选，但适合标准化研究比较"],
  [5, "执行功能", "反馈学习与认知灵活性", "Wisconsin Card Sorting Test (WCST)", "威斯康星卡片分类", "规则推断、反馈学习、集合转换、持续性错误", "非常常见（临床）", "容易做得一头雾水", "核心/扩展均可", "不仅是推理，也包含学习和认知灵活性"],
  [6, "记忆", "工作记忆更新", "N-Back", "N-Back记忆测试", "工作记忆保持、在线更新、负荷效应", "非常常见", "规则常见；2-back有一定负荷", "核心能力范式", "适合基础版；也是医院10分钟加测的常见范式"],
  [7, "记忆", "空间工作记忆", "Spatial Working Memory (SWM)", "空间工作记忆", "空间保持、搜索策略、重复访问错误", "较少见/CANTAB", "确实较难", "专门能力范式", "医院项目已经包含；与N-back不是同一任务"],
  [8, "记忆", "联结/情景学习", "Paired Associates Learning (PAL)", "配对联结学习", "视觉联结学习、情景记忆、学习错误", "常见（临床）", "易懂但随难度增加", "核心能力范式", "基础版记忆建议选两项时，与N-back互补"],
  [9, "记忆", "视觉再认记忆", "Delayed Matching to Sample (DMS)", "延迟匹配", "短时视觉再认、延迟保持、匹配判断", "中等", "较直观", "扩展能力范式", "用于补充N-back/PAL以外的视觉再认记忆"],
  [10, "注意", "持续注意", "Rapid Visual Information Processing (RVP)", "快速视觉信息加工", "持续注意、警觉、序列监控", "较少见/CANTAB", "任务要求持续投入", "扩展能力范式", "医院项目已经包含；不同于动态追踪"],
  [11, "注意", "动态视觉注意", "Multiple Object Tracking (MOT)", "多目标追踪", "动态注意分配、视觉追踪容量", "常见（研究）", "直观、体验感强", "核心能力范式", "当前注意力首选；比RVP更直观"],
  [12, "注意", "情绪注意偏向", "Dot-Probe", "点探测任务", "威胁/情绪线索的注意偏向与脱离", "常见（情绪研究）", "特别简单；单独不像综合能力测评", "专项研究范式", "适合情绪/焦虑研究，不作为通用基础版核心"],
  [13, "注意/执行", "视觉搜索与任务切换", "Trail Making Test (TMT)", "连线任务", "视觉搜索、加工速度、集合切换", "非常常见（临床）", "特别基础、易懂", "临床补充范式", "临床常用，但平板版受视觉运动速度影响"],
  [14, "决策", "经验性风险决策", "Iowa Gambling Task (IGT)", "爱荷华赌博任务", "奖惩学习、长期收益权衡、风险偏好", "常见（研究）", "容易做得一头雾水", "专项研究范式", "适合热执行功能，不作为通用基础版"],
  [15, "决策", "显性概率决策", "Cambridge Gambling Task (CGT)", "剑桥赌博范式", "风险调整、概率判断、下注倾向", "较少见/CANTAB", "容易困惑但指标明确", "专项研究范式", "医院项目已经包含；与IGT机制不同"],
  [16, "基础支持", "反应与加工速度", "Reaction Time Task (RT)", "反应时间任务", "简单/选择反应速度、反应变异", "非常常见", "非常基础", "质量控制/支持项", "单独不构成大脑能力测评，但基础版保留作解释支持"],
  [17, "基础支持", "感觉运动筛查", "Motor Control Task", "运动控制任务", "触屏定位、动作执行、任务理解", "常见（筛查）", "非常基础", "质量控制项", "不作为认知能力分数，主要判断数据是否可解释"],
  [18, "高级认知", "计划与问题解决", "Stockings of Cambridge (SOC)", "剑桥袜袋范式", "多步计划、问题解决、规则内搜索", "较少见/CANTAB", "确实较难", "扩展能力范式", "测计划能力，与Raven并非同一种推理"],
  [19, "高级认知", "流体推理", "Raven's Progressive Matrices", "瑞文矩阵", "抽象关系发现、非言语流体推理", "非常常见", "规则直观，题目逐渐变难", "核心能力范式", "用于认知功能中的推理维度，不等同于完整智力测验"],
];

const basicRows = [
  [1, "质量控制", "Motor", "基础支持", "感觉运动与任务理解", 1.0, "短练习＋定位命中", "排除触屏、运动或理解问题", "命中率、定位误差、动作时间"],
  [2, "基础速度", "RT", "基础支持", "简单/选择反应速度", 2.5, "简单RT＋二选RT", "提供基础加工速度和反应变异信息", "正确RT中位数、变异、遗漏/抢答"],
  [3, "核心", "Stroop", "执行功能", "冲突抑制", 4.0, "4色；一致＋不一致", "抑制维度首选，常见且易解释", "Stroop干扰效应、正确率、RT"],
  [4, "核心", "N-Back", "工作记忆", "保持与在线更新", 4.5, "0-back＋2-back", "常见工作记忆范式，与SWM机制不同", "d′、正确率、遗漏、负荷RT"],
  [5, "核心", "PAL", "记忆", "视觉联结/情景学习", 5.0, "短阶梯；保留学习重试", "与N-back构成两类互补记忆能力", "首试正确、总错误、达到层级"],
  [6, "核心", "MOT", "注意", "动态视觉注意", 4.0, "固定/小梯度目标数", "注意任务直观，体验区分度高", "追踪准确率、容量、负荷曲线"],
  [7, "核心", "WCST", "执行功能", "反馈学习与认知灵活性", 5.0, "短卡组；保留规则切换", "补充推理、反馈学习和集合转换", "完成类别、持续性错误、换规则代价"],
  [8, "核心", "Raven", "高级认知", "非言语流体推理", 5.0, "校准后的短题组", "补足计划以外的关系推理维度", "正确数、难度层级、作答时间"],
];

const extendedRows = [
  [1, "质量控制", "Motor", "基础支持", "感觉运动与任务理解", 1.0, "短练习＋定位命中", "排除触屏、运动或理解问题", "命中率、定位误差、动作时间"],
  [2, "基础速度", "RT", "基础支持", "简单/选择反应速度", 2.5, "简单RT＋二选RT", "支持跨任务解释", "正确RT中位数、变异、遗漏/抢答"],
  [3, "基础版核心", "Stroop", "执行功能", "冲突抑制", 4.0, "4色；一致＋不一致", "常见的冲突控制任务", "干扰效应、正确率、RT"],
  [4, "扩展新增", "SST", "执行功能", "已启动动作取消", 8.0, "动态SSD；保证停止试次数", "与Stroop/Go-NoGo区分反应取消机制", "SSRT、p(respond|stop)、Go RT"],
  [5, "基础版核心", "N-Back", "工作记忆", "保持与在线更新", 4.5, "0-back＋2-back", "常见工作记忆范式", "d′、正确率、遗漏、负荷RT"],
  [6, "基础版核心", "PAL", "记忆", "视觉联结/情景学习", 5.0, "短阶梯；保留学习重试", "补足工作记忆以外的学习记忆", "首试正确、总错误、达到层级"],
  [7, "扩展新增", "DMS", "记忆", "视觉再认与延迟保持", 5.0, "即时＋短/长延迟", "形成工作记忆、联结学习、再认记忆三角", "延迟正确率、选择RT"],
  [8, "基础版核心", "MOT", "注意", "动态视觉注意", 4.0, "固定/小梯度目标数", "直观测量动态追踪能力", "追踪准确率、容量、负荷曲线"],
  [9, "扩展新增", "RVP", "注意", "持续注意与警觉", 5.0, "连续序列；保留足够目标事件", "补充MOT未覆盖的持续警觉", "A′/d′、命中、虚报、RT"],
  [10, "基础版核心", "WCST", "执行功能", "反馈学习与认知灵活性", 5.0, "短卡组；保留规则切换", "覆盖规则学习和集合转换", "完成类别、持续性错误、换规则代价"],
  [11, "扩展新增", "SOC", "高级认知", "多步计划与问题解决", 5.0, "分层难度；限制最高步数", "与Raven区分计划执行和关系推理", "最少步数解题率、规划时间、移动数"],
  [12, "基础版核心", "Raven", "高级认知", "非言语流体推理", 5.0, "校准后的短题组", "补足流体推理维度", "正确数、难度层级、作答时间"],
];

const hospital5Rows = [
  [1, "医院固定", "SWM", "记忆/执行", "空间工作记忆与搜索策略", null, 0, "沿用医院主协议", "重复访问错误、策略分数"],
  [2, "医院固定", "RVP", "注意", "持续注意与警觉", null, 0, "沿用医院主协议", "命中、虚报、A′/d′、RT"],
  [3, "医院固定", "Go/No-Go", "执行功能", "反应抑制", null, 0, "沿用医院主协议", "No-Go误按、Go遗漏、RT"],
  [4, "医院固定", "CGT", "决策", "显性概率与风险决策", null, 0, "沿用医院主协议", "风险调整、下注比例、决策质量"],
  [5, "新增加测", "Stroop", "执行功能", "冲突抑制", 4.0, null, "4色；一致＋不一致；预留约1分钟说明/切换", "干扰效应、正确率、RT"],
];

const hospital10Rows = [
  [1, "医院固定", "SWM", "记忆/执行", "空间工作记忆与搜索策略", null, 0, "沿用医院主协议", "重复访问错误、策略分数"],
  [2, "医院固定", "RVP", "注意", "持续注意与警觉", null, 0, "沿用医院主协议", "命中、虚报、A′/d′、RT"],
  [3, "医院固定", "Go/No-Go", "执行功能", "反应抑制", null, 0, "沿用医院主协议", "No-Go误按、Go遗漏、RT"],
  [4, "医院固定", "CGT", "决策", "显性概率与风险决策", null, 0, "沿用医院主协议", "风险调整、下注比例、决策质量"],
  [5, "新增加测", "Stroop", "执行功能", "冲突抑制", 4.0, null, "4色；一致＋不一致", "干扰效应、正确率、RT"],
  [6, "新增加测", "N-Back", "工作记忆", "保持与在线更新", 5.0, null, "0-back＋2-back；预留约1分钟总切换空间", "d′、正确率、遗漏、负荷RT"],
];

function setBaseSheetStyle(sheet) {
  sheet.showGridLines = false;
  const used = sheet.getUsedRange();
  if (used) {
    used.format.verticalAlignment = "center";
  }
}

function addTitle(sheet, [titleRange, subtitleRange], title, subtitle) {
  sheet.getRange(titleRange).merge();
  sheet.getRange(titleRange).values = [[title]];
  sheet.getRange(titleRange).format = { fill: colors.navy, font: { name: "Microsoft YaHei", size: 18, bold: true, color: colors.white }, horizontalAlignment: "left", verticalAlignment: "center" };
  sheet.getRange(titleRange).format.rowHeight = 34;
  sheet.getRange(subtitleRange).merge();
  sheet.getRange(subtitleRange).values = [[subtitle]];
  sheet.getRange(subtitleRange).format = { fill: colors.lightBlue, font: { name: "Microsoft YaHei", size: 10, color: colors.subtext }, wrapText: true, verticalAlignment: "center" };
  sheet.getRange(subtitleRange).format.rowHeight = 38;
}

function addSummaryCard(sheet, labelRange, valueRange, label, formula, fill) {
  sheet.getRange(labelRange).merge();
  sheet.getRange(labelRange).values = [[label]];
  sheet.getRange(labelRange).format = { fill, font: { name: "Microsoft YaHei", size: 9, bold: true, color: colors.subtext }, horizontalAlignment: "center" };
  sheet.getRange(valueRange).merge();
  sheet.getRange(valueRange).formulas = [[formula]];
  sheet.getRange(valueRange).format = { fill, font: { name: "Microsoft YaHei", size: 16, bold: true, color: colors.navy }, horizontalAlignment: "center", borders: { preset: "outside", style: "thin", color: colors.border } };
}

function styleHeader(sheet, range) {
  sheet.getRange(range).format = { fill: colors.blue, font: { name: "Microsoft YaHei", size: 10, bold: true, color: colors.white }, horizontalAlignment: "center", verticalAlignment: "center", wrapText: true, borders: { preset: "inside", style: "thin", color: "#BFD1FF" } };
  sheet.getRange(range).format.rowHeight = 32;
}

function styleData(sheet, range) {
  sheet.getRange(range).format = { font: { name: "Microsoft YaHei", size: 10, color: colors.text }, verticalAlignment: "center", wrapText: true, borders: { insideHorizontal: { style: "thin", color: "#E2E8F0" }, bottom: { style: "thin", color: colors.border } } };
}

function colorRoleCells(sheet, startRow, roles) {
  const roleFill = { "质量控制": colors.lightSlate, "基础速度": colors.lightSlate, "核心": colors.lightGreen, "基础版核心": colors.lightGreen, "扩展新增": colors.lightPurple, "医院固定": colors.lightSlate, "新增加测": colors.lightAmber };
  roles.forEach((role, index) => {
    const cell = sheet.getRange(`B${startRow + index}`);
    cell.format.fill = roleFill[role] ?? colors.white;
    cell.format.font = { name: "Microsoft YaHei", size: 10, bold: true, color: colors.text };
    cell.format.horizontalAlignment = "center";
  });
}

function addPlanSheet(workbook, config) {
  const sheet = workbook.worksheets.add(config.name);
  addTitle(sheet, ["A1:I1", "A2:I2"], config.title, config.subtitle);
  const headerRow = 7;
  const firstDataRow = 8;
  const lastDataRow = firstDataRow + config.rows.length - 1;
  addSummaryCard(sheet, "A4:B4", "A5:B5", config.card1.label, config.card1.formula(firstDataRow, lastDataRow), colors.lightCyan);
  addSummaryCard(sheet, "D4:E4", "D5:E5", config.card2.label, config.card2.formula(firstDataRow, lastDataRow), colors.lightGreen);
  addSummaryCard(sheet, "G4:H4", "G5:H5", config.card3.label, config.card3.formula(firstDataRow, lastDataRow), colors.lightAmber);
  sheet.getRange(`A${headerRow}:I${lastDataRow}`).values = [config.headers, ...config.rows];
  if (config.hospital) {
    for (let row = firstDataRow; row <= lastDataRow; row++) sheet.getRange(`G${row}`).formulas = [[`=IF(B${row}="新增加测",F${row},0)`]];
  }
  styleHeader(sheet, `A${headerRow}:I${headerRow}`);
  styleData(sheet, `A${firstDataRow}:I${lastDataRow}`);
  sheet.getRange(`A${firstDataRow}:A${lastDataRow}`).format.horizontalAlignment = "center";
  sheet.getRange(`F${firstDataRow}:G${lastDataRow}`).format.numberFormat = "0.0";
  sheet.getRange(`F${firstDataRow}:G${lastDataRow}`).format.horizontalAlignment = "center";
  colorRoleCells(sheet, firstDataRow, config.rows.map((r) => r[1]));
  const table = sheet.tables.add(`A${headerRow}:I${lastDataRow}`, true, config.tableName);
  table.style = "TableStyleMedium2";
  table.showBandedRows = true;
  table.showFilterButton = true;
  const widths = [7, 13, 14, 14, 21, 15, 29, 31, 27];
  "ABCDEFGHI".split("").forEach((col, index) => sheet.getRange(`${col}:${col}`).format.columnWidth = widths[index]);
  for (let row = firstDataRow; row <= lastDataRow; row++) sheet.getRange(`${row}:${row}`).format.rowHeight = 48;
  sheet.freezePanes.freezeRows(headerRow);
  setBaseSheetStyle(sheet);
  return sheet;
}

const workbook = Workbook.create();

const classification = workbook.worksheets.add("01_范式分类");
addTitle(classification, ["A1:J1", "A2:J2"], "19项认知范式：功能分类与讨论结论", "分类以当前App内19项范式为范围；同时保留传统宽分类和本轮讨论后的细分类。‘常见程度’用于方案规划，不等同于常模充分性或临床诊断效度。");
classification.getRange("A5:J24").values = [["序号", "宽分类", "讨论后细分类", "英文/缩写", "中文名称", "核心能力", "常见程度", "易懂/难度", "测评定位", "讨论结论"], ...classificationRows];
styleHeader(classification, "A5:J5");
styleData(classification, "A6:J24");
classification.getRange("A6:A24").format.horizontalAlignment = "center";
classification.getRange("G6:I24").format.horizontalAlignment = "center";
const classTable = classification.tables.add("A5:J24", true, "ParadigmClassificationTable");
classTable.style = "TableStyleMedium2";
classTable.showBandedRows = true;
classTable.showFilterButton = true;
const classWidths = [7, 13, 18, 26, 19, 29, 18, 24, 18, 36];
"ABCDEFGHIJ".split("").forEach((col, index) => classification.getRange(`${col}:${col}`).format.columnWidth = classWidths[index]);
for (let row = 6; row <= 24; row++) classification.getRange(`${row}:${row}`).format.rowHeight = 52;
classification.freezePanes.freezeRows(5);
setBaseSheetStyle(classification);

addPlanSheet(workbook, {
  name: "02_基础版", title: "现有19范式内：基础认知功能版",
  subtitle: "覆盖抑制控制、两类记忆、动态注意、反馈学习/认知灵活性和流体推理；Motor与RT只作质量控制和解释支持。时间为建议净任务时间，不照搬原文档名义时长。",
  rows: basicRows, headers: ["顺序", "层级", "范式", "分类", "主要能力", "建议净时长(min)", "建议短版口径", "入选理由", "主要输出"], tableName: "BasicBatteryTable",
  card1: { label: "范式数量", formula: (s, e) => `=COUNTA(C${s}:C${e})` },
  card2: { label: "核心能力范式", formula: (s, e) => `=COUNTIF(B${s}:B${e},"核心")` },
  card3: { label: "建议净任务时间(min)", formula: (s, e) => `=SUM(F${s}:F${e})` },
});

addPlanSheet(workbook, {
  name: "03_45-60分钟扩展版", title: "现有19范式内：45–60分钟扩展认知功能版",
  subtitle: "在基础版上增加SST、DMS、RVP和SOC，补充动作取消、视觉再认、持续警觉和多步计划。当前设计净任务时间约54分钟；说明、休息和设备切换需另计。",
  rows: extendedRows, headers: ["顺序", "层级", "范式", "分类", "主要能力", "建议净时长(min)", "建议短版口径", "入选理由", "主要输出"], tableName: "ExtendedBatteryTable",
  card1: { label: "范式数量", formula: (s, e) => `=COUNTA(C${s}:C${e})` },
  card2: { label: "相对基础版新增", formula: (s, e) => `=COUNTIF(B${s}:B${e},"扩展新增")` },
  card3: { label: "建议净任务时间(min)", formula: (s, e) => `=SUM(F${s}:F${e})` },
});

addPlanSheet(workbook, {
  name: "04_医院加测≤5分钟", title: "医院项目：新增采集总计不超过5分钟",
  subtitle: "医院固定主任务为SWM、RVP、Go/No-Go和CGT；为积累更常见、常用范式的数据，新增Stroop。新增正式任务目标约4分钟，预留约1分钟用于说明与切换。",
  rows: hospital5Rows, headers: ["顺序", "角色", "范式", "分类", "主要能力", "建议净时长(min)", "计入新增时长(min)", "实施说明", "主要输出"], tableName: "HospitalFiveMinuteTable", hospital: true,
  card1: { label: "医院固定范式", formula: (s, e) => `=COUNTIF(B${s}:B${e},"医院固定")` },
  card2: { label: "新增加测范式", formula: (s, e) => `=COUNTIF(B${s}:B${e},"新增加测")` },
  card3: { label: "新增净任务时间(min)", formula: (s, e) => `=SUM(G${s}:G${e})` },
});

addPlanSheet(workbook, {
  name: "05_医院加测≤10分钟", title: "医院项目：新增采集总计不超过10分钟",
  subtitle: "医院固定主任务不变；新增Stroop＋N-Back，分别积累经典冲突控制和工作记忆更新范式的数据。新增正式任务约9分钟，预留约1分钟用于说明与切换。",
  rows: hospital10Rows, headers: ["顺序", "角色", "范式", "分类", "主要能力", "建议净时长(min)", "计入新增时长(min)", "实施说明", "主要输出"], tableName: "HospitalTenMinuteTable", hospital: true,
  card1: { label: "医院固定范式", formula: (s, e) => `=COUNTIF(B${s}:B${e},"医院固定")` },
  card2: { label: "新增加测范式", formula: (s, e) => `=COUNTIF(B${s}:B${e},"新增加测")` },
  card3: { label: "新增净任务时间(min)", formula: (s, e) => `=SUM(G${s}:G${e})` },
});

const sources = workbook.worksheets.add("06_口径与来源");
addTitle(sources, ["A1:E1", "A2:E2"], "使用口径、限制与来源", "本工作簿用于认知功能测评产品和研究方案讨论，不是完整智力测验，也不直接构成临床诊断协议或普通人常模。");
const sourceRows = [
  ["口径", "测评范围", "当前App内19项认知范式", "不加入语言、词汇、阅读等完整智力量表模块", ""],
  ["口径", "时间定义", "建议净任务时间", "不含被试登记、说明、练习、休息、EEG佩戴和任务切换", ""],
  ["限制", "短版验证", "所有短版需先做小样本试测", "检查完成率、天花板/地板效应、分半或重测信度后再冻结参数", ""],
  ["限制", "临床使用", "能力维度规划不等于诊断效度", "医院项目需固定版本、任务顺序、设备与纳排标准", ""],
  ["本地来源", "范式分类", "认知范式去重分类表.xlsx", "19项名称、宽分类和核心能力", "D:/暑研分夹/范式调研/最终集合/认知范式去重分类表.xlsx"],
  ["本地来源", "参数口径", "范式参数表.xlsx", "现有范式参数及年龄组配置参考", "D:/暑研分夹/范式调研/最终集合/范式参数表.xlsx"],
  ["本地来源", "最终说明", "19份“最终范式说明.md”", "范式定位、C组参数和实现差异", "D:/暑研分夹/范式调研/最终集合/"],
  ["研究来源", "常见临床工具", "认知评估系统综述", "支持Stroop和TMT属于临床研究高频工具", "https://pubmed.ncbi.nlm.nih.gov/33048216/"],
  ["研究来源", "认知维度", "NIH Toolbox Cognition", "支持执行、记忆、注意和加工速度等宽维度划分", "https://nihtoolbox.org/domain/cognition/"],
  ["研究来源", "SST设计", "Stop-Signal Task共识指南", "支持SST不应因时间短而牺牲停止试次数与SSRT质量控制", "https://elifesciences.org/articles/46323"],
  ["讨论结论", "基础版", "Motor、RT、Stroop、N-Back、PAL、MOT、WCST、Raven", "Motor/RT为支持项，其余六项为核心能力范式", "本任务对话，2026-08-17"],
  ["讨论结论", "45–60分钟扩展版", "基础版＋SST、DMS、RVP、SOC", "增加动作取消、视觉再认、持续警觉和多步计划", "本任务对话，2026-08-17"],
  ["讨论结论", "医院≤5分钟", "固定SWM、RVP、Go/No-Go、CGT；新增Stroop", "用于积累常见冲突控制范式数据", "本任务对话，2026-08-17"],
  ["讨论结论", "医院≤10分钟", "固定四项；新增Stroop＋N-Back", "用于积累常见冲突控制和工作记忆范式数据", "本任务对话，2026-08-17"],
];
sources.getRange("A5:E19").values = [["类型", "主题", "来源/结论", "用途或说明", "位置/URL"], ...sourceRows];
styleHeader(sources, "A5:E5");
styleData(sources, "A6:E19");
const sourceTable = sources.tables.add("A5:E19", true, "SourcesAndScopeTable");
sourceTable.style = "TableStyleMedium2";
sourceTable.showBandedRows = true;
sourceTable.showFilterButton = true;
const sourceWidths = [14, 18, 39, 50, 63];
"ABCDE".split("").forEach((col, index) => sources.getRange(`${col}:${col}`).format.columnWidth = sourceWidths[index]);
for (let row = 6; row <= 19; row++) sources.getRange(`${row}:${row}`).format.rowHeight = 48;
sources.freezePanes.freezeRows(5);
setBaseSheetStyle(sources);

await fs.mkdir(outputDir, { recursive: true });
const checks = [
  ["01_范式分类", "A1:J24"], ["02_基础版", "A1:I15"],
  ["03_45-60分钟扩展版", "A1:I19"], ["04_医院加测≤5分钟", "A1:I12"],
  ["05_医院加测≤10分钟", "A1:I13"], ["06_口径与来源", "A1:E19"],
];
for (const [sheetName, range] of checks) {
  const inspected = await workbook.inspect({ kind: "table", range: `${sheetName}!${range}`, include: "values,formulas", tableMaxRows: 24, tableMaxCols: 10, maxChars: 7000 });
  process.stdout.write(`\n### CHECK ${sheetName}\n${inspected.ndjson}\n`);
  const preview = await workbook.render({ sheetName, range, scale: 1.2, format: "png" });
  await fs.writeFile(`${outputDir}/preview_${sheetName.replaceAll(/[<>:"/\\|?*]/g, "_")}.png`, new Uint8Array(await preview.arrayBuffer()));
}
const errors = await workbook.inspect({ kind: "match", searchTerm: "#REF!|#DIV/0!|#VALUE!|#NAME\\?|#N/A", options: { useRegex: true, maxResults: 300 }, summary: "final formula error scan" });
process.stdout.write(`\n### FORMULA ERRORS\n${errors.ndjson}\n`);
const output = await SpreadsheetFile.exportXlsx(workbook);
await output.save(outputPath);
process.stdout.write(`\nOUTPUT=${outputPath}\n`);
