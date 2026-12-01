# -*- coding: utf-8 -*-
"""Pack Sixth Hospital cognitive reports + raw acquisition data for external delivery."""
from __future__ import annotations

import json
import shutil
import zipfile
from datetime import datetime
from pathlib import Path

SRC = Path(r"F:\denoise\data_for_all\date_cloud_cog")
STAMP = datetime.now().strftime("%Y%m%d")
OUT_NAME = f"SixthHospital_CognitiveData_{STAMP}"
OUT = Path(r"F:\denoise\data_for_all") / OUT_NAME

# Cognitive report order
REPORT_PARADIGM = {
    "GONOGO": (1, "GoNoGo", "快速刹车"),
    "RVP": (2, "RVP", "数字哨兵"),
    "CGT": (3, "CGT", "剑桥赌博"),
    "WCST": (4, "WCST", "威斯康星分类"),
    "NBACK": (5, "Nback", "工作记忆"),
}

# Raw data folder layout (friendly names)
RAW_LAYOUT = [
    ("COGNITIVE_BATTERY", "00_组合总清单_COGNITIVE_BATTERY"),
    ("EEG_PERSONAL_CALIB", "01_个体化脑电校准_EEG_PERSONAL_CALIB"),
    ("EEG_EyesClosed", "02_闭眼静息_EEG_EyesClosed"),
    ("GONOGO", "03_GoNoGo_快速刹车"),
    ("RVP", "04_RVP_数字哨兵"),
    ("CGT", "05_CGT_剑桥赌博"),
    ("WCST", "06_WCST_威斯康星分类"),
    ("NBACK", "07_Nback_工作记忆"),
    ("LEADOFF", "08_电极阻抗检测_LEADOFF"),
]

SKIP_ROOT_FILES = {
    "combo_qc_report.md",
    "combo_qc_report.json",
    "app_report_batch_manifest.json",
}


def _safe_copytree(src: Path, dst: Path) -> None:
    if dst.exists():
        shutil.rmtree(dst)
    shutil.copytree(src, dst)


def _normalize_session_dirs(paradigm_dst: Path, code: str) -> None:
    """Rename opaque session_* / timestamp folders to session_01, session_02…"""
    if not paradigm_dst.exists():
        return
    children = sorted(
        [d for d in paradigm_dst.iterdir() if d.is_dir()],
        key=lambda p: p.name,
    )
    for i, child in enumerate(children, 1):
        target = paradigm_dst / f"session_{i:02d}"
        if child.resolve() == target.resolve():
            continue
        if target.exists():
            shutil.rmtree(target)
        child.rename(target)


def _copy_reports(combo: Path, reports_dir: Path, sid: str, manifest: list[str]) -> None:
    reports_dir.mkdir(parents=True, exist_ok=True)
    booklets = [
        p
        for p in combo.iterdir()
        if p.is_file() and p.suffix.lower() == ".pdf" and "综合" in p.name
    ]
    if booklets:
        b = max(booklets, key=lambda p: p.stat().st_mtime)
        name = f"00_{sid}_综合认知报告.pdf"
        shutil.copy2(b, reports_dir / name)
        manifest.append(f"{sid}\t报告\t综合\t报告/{name}")

    for code, (order, en, zh) in REPORT_PARADIGM.items():
        pdir = combo / code
        if not pdir.exists():
            cands = [
                d for d in combo.iterdir() if d.is_dir() and d.name.upper() == code
            ]
            pdir = cands[0] if cands else None  # type: ignore
        if pdir is None:
            continue
        pdfs = [
            p
            for p in pdir.rglob("*.pdf")
            if code in p.name.upper() or "App" in p.name
        ] or list(pdir.rglob("*.pdf"))
        if not pdfs:
            continue
        pdf = max(pdfs, key=lambda p: p.stat().st_mtime)
        fname = f"{order:02d}_{en}_{zh}_{sid}.pdf"
        shutil.copy2(pdf, reports_dir / fname)
        # remove PDF from raw tree later if we copy whole paradigm — better copy raw without App PDFs
        manifest.append(f"{sid}\t报告\t{en}\t报告/{fname}")


def _copy_raw(combo: Path, raw_dir: Path, sid: str, manifest: list[str]) -> None:
    raw_dir.mkdir(parents=True, exist_ok=True)
    for code, folder_name in RAW_LAYOUT:
        src = combo / code
        if not src.exists():
            cands = [
                d for d in combo.iterdir() if d.is_dir() and d.name.upper() == code
            ]
            if not cands:
                continue
            src = cands[0]
        dst = raw_dir / folder_name
        _safe_copytree(src, dst)
        # strip App report PDFs from raw (they live under 报告/)
        for pdf in dst.rglob("*.pdf"):
            if "App" in pdf.name or "报告" in pdf.name or "综合" in pdf.name:
                try:
                    pdf.unlink()
                except OSError:
                    pass
        _normalize_session_dirs(dst, code)
        n_files = sum(1 for f in dst.rglob("*") if f.is_file())
        manifest.append(f"{sid}\t原始数据\t{code}\t原始数据/{folder_name}\t{n_files}个文件")


def _write_inventory(combo: Path, dest: Path, sid: str) -> None:
    """Neutral inventory (no QC blame)."""
    rows = []
    for code, folder_name in RAW_LAYOUT:
        src = combo / code
        if not src.exists():
            continue
        sessions = [d for d in src.iterdir() if d.is_dir()]
        rows.append(
            {
                "paradigm": code,
                "folder": folder_name,
                "sessionCount": len(sessions),
                "hasBehavioralJson": any(src.rglob("*.json")),
                "hasEegFiles": any(src.rglob("*.csv")) or any(src.rglob("*.edf")),
            }
        )
    payload = {
        "subjectId": sid,
        "protocol": "六院认知测评（正式组合）",
        "protocolId": "combo_sixth_hospital_battery",
        "contents": rows,
        "note": "本清单仅描述交付包内已包含的数据类型与会话数量。",
    }
    (dest / "数据清单.json").write_text(
        json.dumps(payload, ensure_ascii=False, indent=2),
        encoding="utf-8",
    )


def main() -> None:
    if OUT.exists():
        shutil.rmtree(OUT)
    OUT.mkdir(parents=True)

    subjects = sorted(p for p in SRC.iterdir() if p.is_dir())
    manifest: list[str] = []

    for i, subj in enumerate(subjects, 1):
        sid = subj.name
        combos = [
            c
            for c in subj.rglob("combo_sixth_hospital_battery_*")
            if c.is_dir()
        ]
        if not combos:
            print("skip", sid)
            continue
        combo = combos[0]
        dest = OUT / f"{i:02d}_{sid}"
        dest.mkdir()

        _copy_reports(combo, dest / "报告", sid, manifest)
        _copy_raw(combo, dest / "原始数据", sid, manifest)
        _write_inventory(combo, dest, sid)
        print("packed", sid)

    subject_bullets = "\n".join(f"- `{p.name}`" for p in subjects)
    readme = f"""# 六院认知测评 · 报告与原始数据包

**版本日期**：{STAMP}  
**内容**：正式「六院认知测评」组合的个体报告（PDF）+ 原始采集数据  
**被试人数**：{len(subjects)} 人

---

## 1. 这是什么

本数据包面向协作分析与归档，包含两类材料：

1. **个体报告（PDF）**  
   与采集端一致的可视化综合报告（行为指标 + 前额脑电摘要）。
2. **原始采集数据**  
   各任务的行为学 JSON、同步脑电（CSV / EDF）、组合总清单，以及电极阻抗检测记录等。

报告解读用于表现展示与随访比较，**不单独构成临床诊断结论**。

---

## 2. 正式组合包含哪些内容

现场正式流程按设计包含：

| 模块 | 说明 |
|:---|:---|
| 个体化脑电校准 | 约 180 秒诱发协议，用于个体化信号准备 |
| 闭眼静息 | 任务间短时静息状态对照（本批每人 3 段） |
| Go/No-Go（快速刹车） | 反应抑制与冲动控制 |
| RVP（数字哨兵） | 持续注意与目标觉察 |
| CGT（剑桥赌博） | 决策权衡与风险偏好 |
| WCST（威斯康星分类） | 规则学习与认知灵活 |
| N-back（工作记忆） | 信息更新与匹配判断 |
| 电极阻抗检测 | 任务前/间隙的电极接触质量记录 |

本正式组合以以上模块构成完整测评链路；交付包已按模块整理，便于对照查阅。

---

## 3. 文件夹结构

```
{OUT_NAME}/
├── README.md
├── 文件清单.txt
├── 01_<被试ID>/
│   ├── 数据清单.json
│   ├── 报告/
│   │   ├── 00_<被试ID>_综合认知报告.pdf
│   │   ├── 01_GoNoGo_快速刹车_<被试ID>.pdf
│   │   ├── … 
│   │   └── 05_Nback_工作记忆_<被试ID>.pdf
│   └── 原始数据/
│       ├── 00_组合总清单_COGNITIVE_BATTERY/
│       ├── 01_个体化脑电校准_EEG_PERSONAL_CALIB/
│       ├── 02_闭眼静息_EEG_EyesClosed/
│       │     ├── session_01/ …
│       │     ├── session_02/ …
│       │     └── session_03/ …
│       ├── 03_GoNoGo_快速刹车/
│       ├── 04_RVP_数字哨兵/
│       ├── 05_CGT_剑桥赌博/
│       ├── 06_WCST_威斯康星分类/
│       ├── 07_Nback_工作记忆/
│       └── 08_电极阻抗检测_LEADOFF/
└── …
```

### 3.1 报告目录

- `00_*_综合认知报告.pdf`：该被试全部认知任务汇总。
- `01`–`05`：单任务报告（通常 2 页：行为总览 + 脑电摘要）。

### 3.2 原始数据目录（每个 session 内常见文件）

| 类型 | 典型文件 | 含义 |
|:---|:---|:---|
| 行为学 | `<范式>_<被试ID>.json` | 试次级行为事件与元数据 |
| 导出说明 | `export_manifest.json` | 会话级导出清单（被试、session、EEG block 对应关系） |
| 脑电映射 | `eeg_block_map.json` | 行为 block 与录制文件夹对应 |
| 脑电原始 | `session_xx/block_*/` 下 `*.csv` / `*.edf` / `info.txt` | 多通道脑电与录制信息 |
| 阻抗检测 | `LEADOFF` 下各次测量 JSON | 电极接触质量记录（无连续 EEG 波形） |

会话文件夹已统一重命名为 `session_01`、`session_02`…，按名称排序即可对应时间顺序。

---

## 4. 本批被试

{subject_bullets}

---

## 5. 建议阅读顺序

1. 打开某被试 `报告/00_*_综合认知报告.pdf` 了解整体表现。  
2. 需要深入时，对照 `原始数据/<任务>/session_*/` 中的行为 JSON 与 EEG 文件。  
3. `数据清单.json` 可快速确认该被试各模块是否齐全。

---

## 6. 版权与保密

请仅在授权协作范围内使用。转寄与存档时请按单位规范保护被试隐私（ID 为研究编码）。
"""
    (OUT / "README.md").write_text(readme, encoding="utf-8")
    (OUT / "文件清单.txt").write_text(
        "被试ID\t类别\t模块\t相对路径\t备注\n" + "\n".join(manifest) + "\n",
        encoding="utf-8",
    )

    zip_path = OUT.with_suffix(".zip")
    if zip_path.exists():
        zip_path.unlink()
    with zipfile.ZipFile(zip_path, "w", compression=zipfile.ZIP_DEFLATED) as zf:
        for f in sorted(OUT.rglob("*")):
            if not f.is_file():
                continue
            arc = f.relative_to(OUT.parent).as_posix()
            info = zipfile.ZipInfo.from_file(f, arc)
            info.flag_bits |= 0x800
            with open(f, "rb") as fh:
                zf.writestr(info, fh.read(), compress_type=zipfile.ZIP_DEFLATED)

    n_pdf = len(list(OUT.rglob("*.pdf")))
    n_json = len(list(OUT.rglob("*.json")))
    n_csv = len(list(OUT.rglob("*.csv")))
    n_edf = len(list(OUT.rglob("*.edf")))
    print("OUT", OUT)
    print("ZIP", zip_path, "MB", round(zip_path.stat().st_size / 1024 / 1024, 2))
    print("pdf", n_pdf, "json", n_json, "csv", n_csv, "edf", n_edf)


if __name__ == "__main__":
    main()
