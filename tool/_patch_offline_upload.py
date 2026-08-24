# -*- coding: utf-8 -*-
import pathlib
import re

root = pathlib.Path("lib/Controller")
pat = re.compile(r"(Future<bool>\s+uploadToCloud\s*\([^)]*\)[^{]*\{)")
imp = "import '../Common/Utils/app_offline_mode.dart';"

for p in sorted(root.glob("*_behavior_controller.dart")):
    text = p.read_text(encoding="utf-8")
    if "uploadToCloud" not in text:
        print("skip(no upload)", p.name)
        continue
    if "AppOfflineMode.enabled" in text:
        print("skip(already)", p.name)
        continue
    if imp not in text:
        lines = text.splitlines(True)
        insert_at = 0
        for i, line in enumerate(lines):
            if line.startswith("import "):
                insert_at = i + 1
        lines.insert(insert_at, imp + "\n")
        text = "".join(lines)

    def repl(m):
        return (
            m.group(1)
            + "\n    if (AppOfflineMode.enabled) return true; // nocloud: local-only"
        )

    new, n = pat.subn(repl, text, count=1)
    if n == 0:
        print("FAIL", p.name)
        continue
    p.write_text(new, encoding="utf-8", newline="\n")
    print("ok", p.name)
