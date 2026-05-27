# 项目文档索引

按用途分区；**Trial 级 EEG 对齐的通用说明**以 [EEG_TRIAL_ALIGNMENT_README.md](EEG_TRIAL_ALIGNMENT_README.md) 为准，单范式文档只写本任务字段与流程。

---

## 入门

| 文件 | 何时读 |
|------|--------|
| [architecture_overview.md](architecture_overview.md) | 刚接手：技术栈、目录结构、模块关系 |
| [UI_STRUCTURE_README.md](UI_STRUCTURE_README.md) | 改页面/路由：界面树、功能耦合点、路由速查 |

---

## 新范式

| 文件 | 何时读 |
|------|--------|
| **[PARADIGMS_MASTER_README.md](PARADIGMS_MASTER_README.md)** | **19 范式总手册**（医生指南索引 + 前额 ERP 对比 + 路由） |
| **[PARADIGM_BUILD_GUIDE.md](PARADIGM_BUILD_GUIDE.md)** | 规划 → 脚手架 → 实现（主文档） |
| [PARADIGM_COPY_CHECKLIST.md](PARADIGM_COPY_CHECKLIST.md) | 实现时逐项勾选 |
| [tool/README.md](../tool/README.md) | `dart run tool/new_paradigm.dart` 参数与生成物 |

---

## 数据与对齐

| 文件 | 何时读 |
|------|--------|
| **[EEG_TRIAL_ALIGNMENT_README.md](EEG_TRIAL_ALIGNMENT_README.md)** | **JSON + CSV 对齐、不用 event.edf、帧补偿、多 Block 索引（权威）** |
| [DATA_STORAGE_README.md](DATA_STORAGE_README.md) | 本地/云端/录制目录、文件格式、上传路径；§11–§12 与对齐文档交叉引用 |

---

## 单范式（实现契约）

| 文件 | 范式 |
|------|------|
| [SST_TRIAL_README.md](SST_TRIAL_README.md) | Stop-Signal Task |
| [STROOP_TRIAL_README.md](STROOP_TRIAL_README.md) | Stroop 色词干扰 |
| [RVP_TRIAL_README.md](RVP_TRIAL_README.md) | RVP 数字哨兵（持续注意） |
| [MOT_TRIAL_README.md](MOT_TRIAL_README.md) | 多目标追踪 (MOT) |
| [MOT_PRESETS.csv](MOT_PRESETS.csv) | MOT 预设参数表（Excel 可打开） |
| [MOT_CLINICIAN_GUIDE.md](MOT_CLINICIAN_GUIDE.md) | MOT 临床操作（可选，后期统一维护） |

新范式脚手架会生成 `docs/{ID}_TRIAL_README.md` 模板。

---

## 硬件

| 文件 | 何时读 |
|------|--------|
| [OSCILLOSCOPE_README.md](OSCILLOSCOPE_README.md) | 蓝牙页示波器、实时波形、Mock、信号缓冲 |

---

---

## 快速导航

| 我想… | 读 |
|--------|-----|
| 新建认知范式 | [PARADIGM_BUILD_GUIDE](PARADIGM_BUILD_GUIDE.md) → 脚手架 → [CHECKLIST](PARADIGM_COPY_CHECKLIST.md) |
| 改 SST / MOT / Stroop / RVP 试次或时间戳 | 对应 `*_TRIAL_README.md` |
| 数据存哪、怎么上传 | [DATA_STORAGE_README](DATA_STORAGE_README.md) |
| EEG 与行为 trial 怎么对齐 | **[EEG_TRIAL_ALIGNMENT_README](EEG_TRIAL_ALIGNMENT_README.md)**（勿从 SST §8 复制长文） |
| 改 UI | [UI_STRUCTURE_README](UI_STRUCTURE_README.md) |
| 看实时脑电波形 | [OSCILLOSCOPE_README](OSCILLOSCOPE_README.md) |
