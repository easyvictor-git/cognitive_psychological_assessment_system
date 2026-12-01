# 高原测评预设

> **预设名称**：高原测评  
> **协议 ID**：`combo_high_altitude_battery`  
> **用途**：同一被试低海拔/高海拔两次认知脑电采集

## 固定流程

1. 180 秒个体化脑电校准；校准说明页后台执行首次 LeadOff。
2. Go/No-Go：六院基础版，160 正式题、40 个 No-Go，约 2 分 50 秒（含练习）。
3. N-back：通用基础版，0/2-back 各 60 题，约 4 分 16 秒（含练习）。
4. 闭眼静息：5 秒闭眼准备 + 60 秒闭眼保持 + 提示音后 5 秒睁眼，共约 70 秒。
5. RVP：六院基础版，700 个正式数字、600 ms SOA，约 7 分 36 秒（含练习）。

Go/No-Go、N-back、RVP 均使用六院现有教学视频。视频实测分别为 37 秒、78 秒、73 秒，共 3 分 08 秒。

## 时间口径

| 组成 | 时长 |
|---|---:|
| 180 秒校准 | 3:00 |
| 三项范式（含练习） | 14:42 |
| 三段教学视频 | 3:08 |
| 中间闭眼静息完整提示协议 | 1:10 |
| **固定内容合计** | **约 22:00** |

说明页阅读、页面切换、电极返工和 LeadOff 未通过后的重测不包含在 22 分钟内。LeadOff 正常时在校准说明页、任务说明页和教学视频期间后台完成，不单独占用计划时间。若严格要求全流程小于 20 分钟，必须删减视频、静息或正式范式参数；当前预设优先保留科研可比性与 ERP 事件数，不做这种压缩。

## LeadOff 与录制

- 与六院正式版相同：开启首次 LeadOff、180 秒校准和范式间 LeadOff；关闭结束后单独复测。
- 全部通道及 REF ≤100 kΩ 为良好；100–200 kΩ 警告但可继续；任一通道 >200 kΩ、饱和或缺失时要求检查并重测。
- 组合级摄像头默认关闭；脑电与已启用的 IMU/陀螺仪按现有链路记录。
- 每次 LeadOff 保存检测位置、阻抗、质量分档及 `comboSessionId`。

## 数据聚合

一次完整运行预期由 `COGNITIVE_BATTERY` 总清单聚合以下项目：

```text
EEG_PERSONAL_CALIB
GONOGO
NBACK
EEG_EyesClosed
RVP
```

所有子记录的 `trials_data.meta` 应包含：

```text
comboProtocolId   = combo_high_altitude_battery
comboProtocolName = 高原测评
comboSessionId    = 本次组合唯一 ID
```

下载脚本先查询 `COGNITIVE_BATTERY`，再按 `comboSessionId` 拉取五项子记录、各自的 `eegBlockManifests` 和全部 `LEADOFF` 测量。低海拔与高海拔两次运行使用不同 `comboSessionId`，由被试 ID、采集阶段和时间信息配对，不能把两次会话合并成同一次组合。
