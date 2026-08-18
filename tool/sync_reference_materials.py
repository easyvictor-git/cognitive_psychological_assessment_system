# -*- coding: utf-8 -*-
"""Copy summer-research and report-design references into docs/references/."""
from pathlib import Path
import shutil

ROOT = Path(__file__).resolve().parents[1]
REFS = ROOT / "docs" / "references"
SRC_FINAL = Path(r"D:\暑研分夹\范式调研\最终集合")
SRC_PARENT = Path(r"D:\暑研分夹\范式调研")


def main() -> None:
    REFS.mkdir(parents=True, exist_ok=True)
    if SRC_FINAL.exists():
        dst = REFS / "暑研最终集合"
        if dst.exists():
            shutil.rmtree(dst)
        shutil.copytree(SRC_FINAL, dst)
        print("synced", dst)
    else:
        print("skip missing", SRC_FINAL)

    if SRC_PARENT.exists():
        dst = REFS / "暑研调研补充"
        dst.mkdir(exist_ok=True)
        for p in SRC_PARENT.iterdir():
            if p.is_file() and p.suffix.lower() in {".xlsx", ".docx", ".pdf", ".txt", ".md"} and not p.name.startswith("~$"):
                shutil.copy2(p, dst / p.name)
                print("copied", p.name)

    rep = REFS / "报告设计表"
    rep.mkdir(exist_ok=True)
    docs = ROOT / "docs"
    for p in docs.iterdir():
        if p.is_file() and (
            "范式报告参数设计表" in p.name
            or "认知范式报告开发工时评估" in p.name
            or p.name == "stroop_report.md"
        ):
            shutil.copy2(p, rep / p.name)
            print("report", p.name)

    inv = []
    for p in sorted(REFS.rglob("*")):
        if p.is_file() and p.name != "_inventory.tsv":
            inv.append(f"{p.relative_to(REFS).as_posix()}\t{p.stat().st_size}")
    (REFS / "_inventory.tsv").write_text("\n".join(inv), encoding="utf-8")
    print("files", len(inv))


if __name__ == "__main__":
    main()
