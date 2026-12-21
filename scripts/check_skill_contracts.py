"""唯讀檢查中央 Skill 結構、分流及具體相對引用；僅使用標準函式庫。

這不是通用 YAML 解析器：frontmatter 僅接受本庫的 name/description
純量或縮排區塊。完整 YAML 語法仍應由環境既有解析器檢查。
"""
from __future__ import annotations

import argparse
from functools import cache
from html import unescape
import json
from pathlib import Path
import re
import shutil
import subprocess
from urllib.parse import unquote, urlsplit

PLATFORMS = {
    "shared": {"Codex", "Antigravity"},
    "codexOnly": {"Codex"},
    "antigravityOnly": {"Antigravity"},
}
NAME = re.compile(r"[a-z0-9]+(?:-[a-z0-9]+)*")
INLINE = re.compile(r"`((?:\.{1,2}/|references/|checklists/|workflows/|templates/|examples/|scripts/|assets/)[\w./-]+\.(?:md|py|ps1|yaml|json))`")
LINK = re.compile(r"\[[^\]]*\]\(\s*(<[^>]+>|[^\s)]+)(?:\s+[\"'][^\n]*?[\"'])?\s*\)")
LINK_DEFINITION = re.compile(r"^ {0,3}\[([^\]]+)\]:\s*(<[^>]+>|\S+)")
REF_LINK_USE = re.compile(r"\[([^\[\]\n]+)\]\[([^\[\]\n]*)\]")
HEADING = re.compile(r"^ {0,3}#{1,6}\s+(.+?)\s*#*\s*$")
FENCE = re.compile(r"^\s*(`{3,}|~{3,})")


BACKTICK_NAME = re.compile(r"`([a-z0-9]+(?:-[a-z0-9]+)*)`")
UTF8_BOM = b"\xef\xbb\xbf"
PS_PARSE_SCRIPT = (
    "[Console]::InputEncoding = [Text.Encoding]::UTF8; "
    "[Console]::OutputEncoding = [Text.Encoding]::UTF8; "
    "$hasErr = $false; "
    "while ($null -ne ($p = [Console]::In.ReadLine())) { "
    "if ([string]::IsNullOrWhiteSpace($p)) { continue }; "
    "$t = $null; $e = $null; "
    "[void][System.Management.Automation.Language.Parser]::ParseFile($p, [ref]$t, [ref]$e); "
    "if ($e -and $e.Count -gt 0) { "
    "$hasErr = $true; "
    "foreach ($err in $e) { Write-Output ($p + '|' + $err.Extent.StartLineNumber + '|' + $err.Message) } "
    "} "
    "}; if ($hasErr) { exit 2 }"
)


def check_ps1_files(root: Path, ps1_files: list[Path]) -> list[str]:
    """檢查 .ps1 為單一含 BOM UTF-8 並通過 PowerShell 語法解析。"""
    errors: list[str] = []
    syntax_targets: list[Path] = []
    for ps1 in ps1_files:
        rel = ps1.relative_to(root)
        raw = ps1.read_bytes()
        if raw.startswith(UTF8_BOM + UTF8_BOM):
            errors.append(f"{rel}: 偵測到雙重 UTF-8 BOM")
            continue
        if not raw.startswith(UTF8_BOM):
            errors.append(f"{rel}: 缺少 UTF-8 BOM（須為單一含 BOM UTF-8 以相容 PS 5.1）")
        syntax_targets.append(ps1)
    if not syntax_targets:
        return errors
    shell = shutil.which("powershell.exe") or shutil.which("powershell") or shutil.which("pwsh")
    if not shell:
        return errors
    stdin_data = "\n".join(str(p) for p in syntax_targets) + "\n"
    proc = subprocess.run(
        [shell, "-NoProfile", "-NonInteractive", "-Command", PS_PARSE_SCRIPT],
        input=stdin_data,
        text=True,
        encoding="utf-8",
        capture_output=True,
        check=False,
    )
    if proc.returncode != 0:
        for line in proc.stdout.splitlines():
            parts = line.split("|", 2)
            if len(parts) == 3:
                try:
                    rel = Path(parts[0]).resolve().relative_to(root)
                except ValueError:
                    rel = Path(parts[0])
                errors.append(f"{rel}: PowerShell 語法錯誤（第 {parts[1]} 行）：{parts[2]}")
        if not proc.stdout.strip():
            errors.append(f"PowerShell 語法檢查執行失敗：{proc.stderr.strip() or proc.returncode}")
    return errors


def frontmatter(text: str) -> dict[str, str]:
    """驗證本庫有限格式；拒絕重複、未知欄位及多行或區塊純量。"""
    lines = text.splitlines()
    if not lines or lines[0] != "---":
        raise ValueError("缺少 frontmatter 起始分隔線")
    fields: dict[str, str] = {}
    for line in lines[1:]:
        if line == "---":
            if set(fields) != {"name", "description"} or not all(v.strip() for v in fields.values()):
                raise ValueError("只允許非空 name 與 description")
            return fields
        if not line.strip():
            continue
        if line[0].isspace():
            raise ValueError("不允許縮排或多行 frontmatter")
        match = re.fullmatch(r"(name|description):\s*(.*)", line)
        if not match or match[1] in fields:
            raise ValueError("未知或重複 frontmatter 欄位")
        key, value = match.groups()
        if value in (">", ">-", "|", "|-"):
            raise ValueError(f"{key} 不允許區塊純量 ({value})")
        fields[key] = value.strip('"\'')
    raise ValueError("缺少 frontmatter 結束分隔線")


def prose_lines(text: str):
    fence = None
    for line in text.splitlines():
        marker = FENCE.match(line)
        if marker:
            if fence is None:
                fence = marker[1][0]
            elif marker[1][0] == fence:
                fence = None
            continue
        if fence is None:
            yield line


@cache
def markdown_anchors(text: str) -> set[str]:
    """解析本庫使用的 Markdown 標題與顯式 HTML 錨點。"""
    ids: set[str] = set()
    previous = ""
    for line in prose_lines(text):
        match = HEADING.match(line)
        heading = match[1] if match else ""
        if re.fullmatch(r" {0,3}(?:=+|-+)\s*", line):
            heading = previous.strip()
        if heading:
            heading = re.sub(r"!?\[([^\]]*)\]\([^)]*\)", r"\1", heading)
            heading = re.sub(r"<[^>]+>", "", heading)
            slug = re.sub(r"[^\w\- ]", "", unescape(heading).lower()).replace(" ", "-")
            anchor, suffix = slug, 1
            while anchor in ids:
                anchor = f"{slug}-{suffix}"
                suffix += 1
            ids.add(anchor)
        ids.update(re.findall(r"""<[^>]+\s(?:id|name)=["']([^"']+)["']""", line))
        previous = line if not match else ""
    return ids


def check(root: Path) -> tuple[list[str], dict[str, int]]:
    errors: list[str] = []
    skills = (root / "configs/skills").resolve()
    try:
        manifest = json.loads((root / "configs/skills-manifest.json").read_text(encoding="utf-8"))
        if not isinstance(manifest, dict) or manifest.get("schemaVersion") != 2:
            raise ValueError("預期 Manifest schemaVersion=2")
        sets = {g: manifest[g] for g in PLATFORMS}
        if not all(isinstance(v, list) and all(isinstance(n, str) and NAME.fullmatch(n) for n in v) for v in sets.values()):
            raise ValueError("分流須為合法 Skill 名稱陣列")
    except (OSError, ValueError, KeyError, TypeError) as exc:
        return [f"Manifest: {exc}"], {}
    assigned = [n for group in sets.values() for n in group]
    if len(assigned) != len(set(assigned)):
        errors.append("Manifest 分流重複")
    platforms = {name: PLATFORMS[group] for group, names in sets.items() for name in names}
    actual = {p.name for p in skills.iterdir() if p.is_dir()}
    if set(assigned) != actual:
        errors.append(f"Manifest/目錄不一致：{sorted(set(assigned) ^ actual)}")
    links = inline = 0
    ps1_files: list[Path] = []
    for name in sorted(actual):
        home = skills / name
        ps1_files.extend(sorted(home.rglob("*.ps1")))
        try:
            fields = frontmatter((home / "SKILL.md").read_text(encoding="utf-8"))
            if fields["name"] != name or not NAME.fullmatch(fields["name"]):
                errors.append(f"{name}: frontmatter name 與目錄不符")
        except (OSError, ValueError) as exc:
            errors.append(f"{name}: {exc}")
        for p in sorted(home.rglob("*.md")):
            defined_labels: set[str] = set()
            used_labels: list[str] = []
            lines = list(prose_lines(p.read_text(encoding="utf-8")))
            for line in lines:
                definition = LINK_DEFINITION.match(line)
                if definition:
                    defined_labels.add(definition[1].strip().lower())
                else:
                    stripped = re.sub(r"`[^`\n]*`", "", line)
                    for text_label, ref_label in REF_LINK_USE.findall(stripped):
                        label = (ref_label or text_label).strip().lower()
                        if label:
                            used_labels.append(label)
                for target in [definition[2]] if definition else LINK.findall(line):
                    ref = target.strip("<>")
                    parsed = urlsplit(ref)
                    if parsed.scheme or parsed.netloc or not (parsed.path or parsed.fragment):
                        continue
                    path = (p.parent / unquote(parsed.path)).resolve() if parsed.path else p
                    links += 1
                    if not path.is_relative_to(skills) or not path.is_file():
                        errors.append(f"{p.relative_to(root)}: 無效相對連結 {ref}")
                        continue
                    missing = platforms.get(name, set()) - platforms.get(path.relative_to(skills).parts[0], set())
                    if missing:
                        errors.append(f"{p.relative_to(root)}: {ref} 未部署到 {', '.join(sorted(missing))}")
                    if parsed.fragment and path.suffix.lower() == ".md":
                        if unquote(parsed.fragment) not in markdown_anchors(path.read_text(encoding="utf-8")):
                            errors.append(f"{p.relative_to(root)}: 找不到 Markdown 章節 {ref}")
                mentioned = [n for n in BACKTICK_NAME.findall(line) if n in actual and n != name]
                for ref in INLINE.findall(line):
                    # 行內 references/ 路徑依文件位置、本 Skill 或同列反引號明示之其他 Skill 擁有者解析。
                    candidates = [(p.parent / ref).resolve(), (home / ref).resolve()]
                    candidates.extend((skills / owner / ref).resolve() for owner in mentioned)
                    inline += 1
                    target = next((c for c in candidates if c.is_relative_to(skills) and c.is_file()), None)
                    if target is None:
                        errors.append(f"{p.relative_to(root)}: 無效行內引用 {ref}")
                    else:
                        missing = platforms.get(name, set()) - platforms.get(target.relative_to(skills).parts[0], set())
                        if missing:
                            errors.append(f"{p.relative_to(root)}: {ref} 未部署到 {', '.join(sorted(missing))}")
            for label in used_labels:
                if label not in defined_labels:
                    errors.append(f"{p.relative_to(root)}: 找不到參考式連結定義 [{label}]")
    errors.extend(check_ps1_files(root, ps1_files))
    return errors, {"skills": len(actual), "links": links, "inline_refs": inline,
                    "ps1_files": len(ps1_files),
                    "deployment_targets": sum(len(names) * len(PLATFORMS[group]) for group, names in sets.items())}


def main() -> int:
    parser = argparse.ArgumentParser(description=__doc__)
    parser.add_argument("--root", type=Path, default=Path(__file__).resolve().parents[1])
    args = parser.parse_args()
    errors, counts = check(args.root.resolve())
    for error in errors:
        print("FAIL:", error)
    print(json.dumps({"passed": not errors, **counts}, ensure_ascii=False))
    return bool(errors)


if __name__ == "__main__":
    raise SystemExit(main())
