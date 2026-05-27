# 范式批量落地计划（Excel 最终集合 → App）

> **目的**：你出门期间与回来后，按同一套流程把 `范式参数表.xlsx` 中 19 个范式全部对齐到 Stroop / MOT / RVP / SST 标准。  
> **更新**：2026-05-22

---

## 1. 范围盘点

### 1.1 参数表中的 19 个范式

| # | 范式 | 建议 `id` | App 现状 | 新模板状态 |
|---|------|-----------|----------|------------|
| 01 | Stroop | `stroop` | 有（新） | ✅ 已完成 |
| 02 | Go/No-Go | `gonogo` | 旧「信号守卫」 | ⬜ 待替换 |
| 03 | Stop Signal | `sst` | 有（新） | ✅ 已完成 |
| 04 | Flanker | `flanker` | 无 | ⬜ 新建 |
| 05 | WCST | `wcst` | 旧「秘密规则」 | ⬜ 待替换 |
| 06 | N-Back | `nback` | 旧「时空回响」 | ⬜ 待替换 |
| 07 | SWM | `swm` | 无 | ⬜ 新建 |
| 08 | PAL | `pal` | 旧「记忆寻宝图」`card` | ⬜ 待替换（先确认是否同一任务） |
| 09 | DMS | `dms` | 无 | ⬜ 新建 |
| 10 | RVP | `rvp` | 有（新） | ✅ 已完成 |
| 11 | MOT | `mot` | 有（新） | ✅ 已完成 |
| 12 | Dot-Probe | `dotprobe` | 旧「闪电定位器」 | ⬜ 待替换 |
| 13 | TMT | `tmt` | 旧「数字字母迷宫」 | ⬜ 待替换 |
| 14 | IGT | `igt` | 旧「幸运挑战」 | ⬜ 待替换 |
| 15 | CGT | `cgt` | 无 | ⬜ 新建 |
| 16 | RT | `rt` | 无 | ⬜ 新建 |
| 17 | Motor | `motor` | 无 | ⬜ 新建 |
| 18 | SOC | `soc` | 无 | ⬜ 新建 |
| 19 | Raven | `raven` | 无 | ⬜ 新建 |

**不在 19 项内、但 App 已有**：恐惧图片 `fear_image`、情绪识别 `fert` — 是否纳入本轮需你确认。

### 1.2 暑研「最终集合」交付物（每个范式一套）

| 交付物 | 路径约定 | 当前 |
|--------|----------|------|
| 参数来源 | `范式参数表.xlsx` + `范式可调参数全年龄组推荐值.txt` | ✅ 有 |
| 最终范式说明 | `D:\暑研分夹\范式调研\最终集合\{NAME}_最终范式说明.md` | 仅 MOT、RVP |
| 技术 Trial 文档 | `docs/{ID}_TRIAL_README.md` | MOT、SST、Stroop、RVP |
| 医生说明 | `docs/{ID}_CLINICIAN_GUIDE.md` | 仅 MOT |
| 前额 ERP 对比 | **待建** `docs/FRONTAL_ERP_PARADIGM_COMPARISON.md` | 空 |
| Flutter 实现 | `{id}_task_config.dart` + `{id}_game.dart` + `{id}_behavior_controller.dart` | 4/19 新模板 |
| 路由 / 入口 | `router.dart` + `main.dart` taskItems | 新旧混用 |

---

## 2. 标准流程（与你说的一致）

每个范式按 [PARADIGM_BUILD_GUIDE.md](PARADIGM_BUILD_GUIDE.md) + [PARADIGM_COPY_CHECKLIST.md](PARADIGM_COPY_CHECKLIST.md)：

```
规划（名片 + 时间戳表 + C 组默认）
  → dart run tool/new_paradigm.dart --id ... --title ...
  → task_config：Block × 难度阶梯 + buildFullSchedule() + C 组预设 + ERP 预设（若前额）
  → game：Config / Tutorial / GameEngine + ParadigmEegSessionTracker
  → controller：JSON + 录制目录 + upload
  → docs/{ID}_TRIAL_README.md
  → 暑研 {NAME}_最终范式说明.md（含 §与传统/§与经典后部 ERP 差异）
  → docs/{ID}_CLINICIAN_GUIDE.md（医生向，可简版）
  → router + main；删除或下线旧实现
  → 你回来后：单范式联调（Mock → 真机 → CSV 对齐）
```

**替换旧范式时**：先在新路由跑通 → 再删旧 `*_instruction_page` / 旧单文件任务 → 更新 `taskItems` 一条，避免主列表同时出现两个入口。

---

## 3. 能否「一次全生成完」？

| 层级 | 一次批量可做？ | 说明 |
|------|----------------|------|
| A. 文档骨架 | ✅ 可以 | 19 份 `*_最终范式说明.md` 模板 + `*_TRIAL_README.md` + 前额对比总表 |
| B. Flutter 脚手架 | ✅ 可以 | `new_paradigm.dart` 批量生成 config/game/controller（GameEngine 仍为占位） |
| C. C 组参数写入 config | ⚠️ 部分 | 需按范式读 txt/Excel，逐个人工校对 |
| D. 可玩 GameEngine + EEG 对齐 | ❌ 不能一次做完 | 每范式 UI/状态机差异大，需逐个实现与调试 |
| E. 删旧代码并保证 App 可编译可测 | ❌ 不能一次做完 | 删早了会断路由；应「新通旧删」 |

**结论**：你出门期间适合做完 **A+B**（+ 总计划表）；回来后按优先级做 **C→D→E**，一个一个调。若要求「全部可上线可测」，需要多轮会话（粗估 **15 个待办范式 × 每范式 0.5–2 天** 实现量，视旧代码复用而定）。

---

## 4. 流程里仍不清晰、需你拍板的点

1. **年龄组**：配置页默认只暴露 **C 组（18–35）**，还是 UI 可选 A–E？（影响每个滑条默认值与预设数量。）
2. **ERP 预设规则**：是否统一「行为学 = 文献/CANTAB」「ERP = 提高可叠加试次数/略调 SOA」？（RVP 已用 N=10；Stroop/MOT/Flanker 等需逐范式定。）
3. **旧任务映射**：`card` 是否即 **PAL**？`gonogo` 与 Excel Go/No-Go 是否同一套指标？确认后再删旧文件。
4. **非 19 项任务**：`fear_image`、`fert` 本轮改不改？
5. **医生 README**：是否与 `*_CLINICIAN_GUIDE.md` 同一份？给谁看（临床医生 / 操作员）？
6. **前额脑电对比表**：列哪些范式、对比维度（电极假设、对齐点、成分、试次数策略）— 可参考 `MOT_最终范式说明.md` §EEG。
7. **批量顺序**：建议按疾病包优先级（如 ADHD：SST→RVP→Go/No-Go→SWM）还是按实现难度（先 Flanker/N-back 离散试次）？
8. **出门期间授权**：是否允许仅生成脚手架+文档 **不删旧代码**（App 可编译），还是必须「见一个删一个」？

---

## 5. 建议批量顺序（回来后调试）

**第一批（离散试次、与 Stroop 相近）**  
Flanker → N-back → Go/No-Go → DMS  

**第二批（已有旧 UI、改造成本中）**  
Dot-Probe → TMT → WCST → IGT  

**第三批（交互复杂 / 长时程）**  
PAL → SWM → CGT → SOC → Raven  

**第四批（校准类）**  
RT → Motor  

每完成一个：勾选 [PARADIGM_COPY_CHECKLIST.md](PARADIGM_COPY_CHECKLIST.md) + 更新下表。

---

## 6. 进度勾选（手动更新）

- [x] 01 Stroop  
- [x] 02 Go/No-Go  
- [x] 03 SST  
- [x] 04 Flanker  
- [x] 05 WCST  
- [x] 06 N-Back  
- [x] 07 SWM  
- [x] 08 PAL  
- [x] 09 DMS  
- [x] 10 RVP  
- [x] 11 MOT  
- [x] 12 Dot-Probe  
- [x] 13 TMT  
- [x] 14 IGT  
- [x] 15 CGT  
- [x] 16 RT  
- [x] 17 Motor  
- [x] 18 SOC  
- [x] 19 Raven  
- [x] `PARADIGMS_MASTER_README.md`（含前额 ERP 对比）  
- [x] 19× `*_CLINICIAN_GUIDE.md` + 暑研 `*_最终范式说明.md`

---

## 7. 你回来后第一句话可带的信息

任选回复即可开工单范式：

- 年龄组策略（仅 C / 全 A–E）  
- 是否先 **gonogo** 或 **flanker**  
- `card` 是否等于 PAL  
- 出门期间是否同意：**只生成文档+脚手架，不删旧代码**
