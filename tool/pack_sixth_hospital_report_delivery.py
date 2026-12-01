# -*- coding: utf-8 -*-
"""Build a friendlier delivery copy of Sixth Hospital cognitive PDF reports."""
from __future__ import annotations

import shutil
import zipfile
from datetime import datetime
from pathlib import Path

SRC = Path(r"F:\denoise\data_for_all\date_cloud_cog")
STAMP = datetime.now().strftime("%Y%m%d")
OUT_NAME = f"SixthHospital_CognitiveReports_{STAMP}"
OUT = Path(r"F:\denoise\data_for_all") / OUT_NAME

PARADIGM = {
    "GONOGO": (1, "GoNoGo", "快速刹车"),
    "RVP": (2, "RVP", "数字哨兵"),
    "CGT": (3, "CGT", "剑桥赌博"),
    "WCST": (4, "WCST", "威斯康星分类"),
    "NBACK": (5, "Nback", "工作记忆"),
}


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
            print("skip no combo", sid)
            continue
        combo = combos[0]
        dest = OUT / f"{i:02d}_{sid}"
        dest.mkdir()

        booklets = [
            p
            for p in combo.iterdir()
            if p.is_file() and p.suffix.lower() == ".pdf" and "综合" in p.name
        ]
        if booklets:
            b = max(booklets, key=lambda p: p.stat().st_mtime)
            target = dest / f"00_{sid}_综合认知报告.pdf"
            shutil.copy2(b, target)
            manifest.append(f"{sid}\t综合报告\t{target.name}")

        for code, (order, en, zh) in PARADIGM.items():
            pdir = combo / code
            if not pdir.exists():
                cands = [
                    d
                    for d in combo.iterdir()
                    if d.is_dir() and d.name.upper() == code
                ]
                pdir = cands[0] if cands else None  # type: ignore
            if pdir is None:
                print("missing", sid, code)
                continue
            pdfs = [
                p
                for p in pdir.rglob("*.pdf")
                if code in p.name.upper() or "App" in p.name
            ] or list(pdir.rglob("*.pdf"))
            if not pdfs:
                print("no pdf", sid, code)
                continue
            pdf = max(pdfs, key=lambda p: p.stat().st_mtime)
            fname = f"{order:02d}_{en}_{zh}_{sid}.pdf"
            shutil.copy2(pdf, dest / fname)
            manifest.append(f"{sid}\t{en}\t{fname}")
            print("OK", sid, code, "->", fname)

    subject_bullets = "\n".join(f"- `{p.name}`" for p in subjects)
    readme = f"""# 六院认知测评 · 个体报告数据包

**版本日期**：{STAMP}  
**内容**：正式「六院认知测评」组合完成后的个体化综合报告（PDF）  
**被试人数**：{len(subjects)} 人

---

## 1. 这是什么

本数据包汇总了一次标准化**认知功能测评组合**的个体报告。  
每位被试完成同一套正式流程后，系统根据其行为表现与同步记录的前额脑电信号，自动生成与采集端一致的可视化报告。

报告可用于：

- 了解个体在多项核心认知维度上的表现结构
- 作为后续专业脑电 / 行为学深入分析的配套说明材料
- 研究归档与协作交流时的统一交付格式

> 说明：报告中的解读用于表现展示与随访比较，**不单独构成临床诊断结论**。

---

## 2. 测评组合包含哪些任务

本正式组合按设计包含以下 **5 项认知任务**（现场流程中另含个体化脑电校准与闭眼静息段落，用于信号准备与状态对照；本数据包以认知任务报告为主）：

| 序号 | 报告文件前缀 | 任务 | 主要考察 |
|:---:|:---|:---|:---|
| 01 | GoNoGo | 快速刹车（Go/No-Go） | 反应抑制与冲动控制 |
| 02 | RVP | 数字哨兵 | 持续注意与目标觉察 |
| 03 | CGT | 剑桥赌博 | 决策权衡与风险偏好 |
| 04 | WCST | 威斯康星分类 | 规则学习与认知灵活 |
| 05 | Nback | 工作记忆 | 信息更新与匹配判断 |

每位被试文件夹内另有一份 **`00_*_综合认知报告.pdf`**，按任务汇总，便于一次浏览全貌。

---

## 3. 文件夹怎么读

```
{OUT_NAME}/
├── README.md                          ← 本说明
├── 文件清单.txt
├── 01_<被试ID>/
│   ├── 00_<被试ID>_综合认知报告.pdf
│   ├── 01_GoNoGo_快速刹车_<被试ID>.pdf
│   ├── 02_RVP_数字哨兵_<被试ID>.pdf
│   ├── 03_CGT_剑桥赌博_<被试ID>.pdf
│   ├── 04_WCST_威斯康星分类_<被试ID>.pdf
│   └── 05_Nback_工作记忆_<被试ID>.pdf
├── 02_<被试ID>/
└── …
```

- **被试 ID** 为现场建档编码（例如 `s120101113-0w`），便于与原始数据、分析脚本对齐。
- 单任务 PDF 一般为 **2 页**：第 1 页为认知效能总览、智能解读与行为过程；第 2 页为脑电相关摘要与会话信息。
- 文件名采用「序号 + 英文缩写 + 中文名 + 被试 ID」，在 Windows / macOS 下均可稳定显示与排序。

---

## 4. 本批被试

{subject_bullets}

---

## 5. 使用建议

1. 先打开各被试的 **综合认知报告**，建立整体印象。
2. 再按研究问题查阅对应单任务报告（例如关注抑制控制时重点看 Go/No-Go）。
3. 若需原始试次 JSON、EEG CSV/EDF 等科研级原料，请另行索取完整数据包；本压缩包侧重**可读报告交付**。

---

## 6. 版权与保密

请仅在授权协作范围内使用。转寄、存档时请注意被试隐私保护（ID 已为研究编码，仍建议按单位规范管理）。
"""
    (OUT / "README.md").write_text(readme, encoding="utf-8")
    (OUT / "文件清单.txt").write_text(
        "被试ID\t任务\t文件名\n" + "\n".join(manifest) + "\n",
        encoding="utf-8",
    )

    zip_path = OUT.with_suffix(".zip")
    if zip_path.exists():
        zip_path.unlink()
    with zipfile.ZipFile(zip_path, "w", zipfile.ZIP_DEFLATED) as zf:
        for f in OUT.rglob("*"):
            if f.is_file():
                zf.write(f, f.relative_to(OUT.parent).as_posix())

    pdf_mb = sum(f.stat().st_size for f in OUT.rglob("*.pdf")) / 1024 / 1024
    print("OUT", OUT)
    print("ZIP", zip_path, "MB", round(zip_path.stat().st_size / 1024 / 1024, 2))
    print("PDF_MB", round(pdf_mb, 2))
    print("PDF_COUNT", len(list(OUT.rglob("*.pdf"))))


if __name__ == "__main__":
    main()
