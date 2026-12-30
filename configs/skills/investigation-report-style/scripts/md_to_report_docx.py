#!/usr/bin/env python3
# -*- coding: utf-8 -*-
"""Zero-dependency Markdown-to-DOCX renderer for Taiwanese investigation reports.

Uses only the Python standard library (zipfile + xml.etree.ElementTree).
Inherits styles, multi-level numbering, page margins, header (including any
embedded emblem image and dynamic PAGE/NUMPAGES fields), and footer (including
dynamic ROC date fields) directly from a .dotx/.docx template.
"""
from __future__ import annotations

import argparse
import os
import re
import sys
import zipfile
from pathlib import Path
from xml.sax.saxutils import escape
import xml.etree.ElementTree as ET

W_NS = "http://schemas.openxmlformats.org/wordprocessingml/2006/main"
R_NS = "http://schemas.openxmlformats.org/officeDocument/2006/relationships"
W = f"{{{W_NS}}}"

TEMPLATE_CT = "application/vnd.openxmlformats-officedocument.wordprocessingml.template.main+xml"
DOCUMENT_CT = "application/vnd.openxmlformats-officedocument.wordprocessingml.document.main+xml"

# Printable width of A4 (11906 twips) minus left/right margins (1080 * 2 = 2160)
CONTENT_WIDTH_TWIPS = 9746

# Strip redundant manual prefixes when mapping Markdown headings to auto-numbered Heading1..5
MANUAL_PREFIX_PATTERNS = {
    1: re.compile(r"^[壹貳參肆伍陸柒捌玖拾]+、\s*"),
    2: re.compile(r"^[一二三四五六七八九十]+、\s*"),
    3: re.compile(r"^[（(][一二三四五六七八九十]+[）)]\s*"),
    4: re.compile(r"^\d+[、.．]\s*"),
    5: re.compile(r"^[（(]\d+[）)]\s*"),
}

PHOTO_RE = re.compile(r"^\[PHOTO:(\d+)x(\d+)(?:\s*\|\s*(.*))?\]$", re.IGNORECASE)
BOLD_SPLIT_RE = re.compile(r"(\*\*[^*]+\*\*)")


def render_runs(text: str, sz_half_pt: int | None = None, force_bold: bool = False) -> str:
    """Render inline text with **bold** segments into <w:r> elements."""
    parts = BOLD_SPLIT_RE.split(text)
    out: list[str] = []
    for part in parts:
        if not part:
            continue
        is_bold = force_bold
        content = part
        if part.startswith("**") and part.endswith("**") and len(part) > 4:
            is_bold = True
            content = part[2:-2]
        rpr_items = ['<w:rFonts w:ascii="標楷體" w:eastAsia="標楷體" w:hAnsi="標楷體"/>']
        if is_bold:
            rpr_items.append("<w:b/>")
        if sz_half_pt is not None:
            rpr_items.append(f'<w:sz w:val="{sz_half_pt}"/><w:szCs w:val="{sz_half_pt}"/>')
        rpr = f"<w:rPr>{''.join(rpr_items)}</w:rPr>"
        out.append(f'<w:r>{rpr}<w:t xml:space="preserve">{escape(content)}</w:t></w:r>')
    return "".join(out) or '<w:r><w:t xml:space="preserve"> </w:t></w:r>'


def make_paragraph(text: str, style_id: str = "Normal", extra_ppr: str = "", sz_half_pt: int | None = None, bold: bool = False) -> str:
    ppr = f'<w:pPr><w:pStyle w:val="{style_id}"/>{extra_ppr}</w:pPr>'
    return f"<w:p>{ppr}{render_runs(text, sz_half_pt=sz_half_pt, force_bold=bold)}</w:p>"


def make_markdown_table(rows: list[list[str]]) -> str:
    if not rows:
        return ""
    col_count = max(len(r) for r in rows)
    col_w = CONTENT_WIDTH_TWIPS // max(col_count, 1)
    grid = "".join(f'<w:gridCol w:w="{col_w}"/>' for _ in range(col_count))
    tr_xml: list[str] = []
    for r_idx, row in enumerate(rows):
        padded = row + [""] * (col_count - len(row))
        is_hdr = r_idx == 0
        tr_pr = "<w:trPr><w:cantSplit/>" + ("<w:tblHeader/>" if is_hdr else "") + "</w:trPr>"
        tcs: list[str] = []
        for cell in padded:
            shd = '<w:shd w:val="clear" w:color="auto" w:fill="F2F2F2"/>' if is_hdr else ""
            jc = '<w:jc w:val="center"/>' if is_hdr else '<w:jc w:val="left"/>'
            p_xml = (
                f'<w:p><w:pPr><w:spacing w:before="40" w:after="40" w:line="340" w:lineRule="exact"/>'
                f'<w:ind w:left="0" w:firstLine="0"/>{jc}</w:pPr>'
                f'{render_runs(cell.strip(), sz_half_pt=24, force_bold=is_hdr)}</w:p>'
            )
            tcs.append(
                f'<w:tc><w:tcPr><w:tcW w:w="{col_w}" w:type="dxa"/><w:vAlign w:val="center"/>{shd}</w:tcPr>{p_xml}</w:tc>'
            )
        tr_xml.append(f"<w:tr>{tr_pr}{''.join(tcs)}</w:tr>")
    return (
        "<w:tbl>"
        f'<w:tblPr><w:tblStyle w:val="TableGrid"/><w:tblW w:w="{CONTENT_WIDTH_TWIPS}" w:type="dxa"/>'
        '<w:jc w:val="center"/><w:tblLayout w:type="fixed"/></w:tblPr>'
        f"<w:tblGrid>{grid}</w:tblGrid>"
        f"{''.join(tr_xml)}"
        "</w:tbl>"
    )


def make_photo_table(rows: int, cols: int, captions: list[str]) -> str:
    rows = max(1, min(rows, 10))
    cols = max(1, min(cols, 4))
    col_w = CONTENT_WIDTH_TWIPS // cols
    grid = "".join(f'<w:gridCol w:w="{col_w}"/>' for _ in range(cols))
    tr_xml: list[str] = []
    cap_idx = 0
    for r in range(rows):
        # Image slot row (~5 cm height, keepNext binds image row to caption row on same page)
        img_tcs = []
        cap_tcs = []
        for c in range(cols):
            img_p = (
                '<w:p><w:pPr><w:keepNext/><w:spacing w:before="0" w:after="0" w:line="300" w:lineRule="exact"/>'
                '<w:ind w:left="0"/><w:jc w:val="center"/></w:pPr>'
                + render_runs("[貼上照片]", sz_half_pt=22)
                + "</w:p>"
            )
            img_tcs.append(
                f'<w:tc><w:tcPr><w:tcW w:w="{col_w}" w:type="dxa"/><w:vAlign w:val="center"/></w:tcPr>{img_p}</w:tc>'
            )
            cap = captions[cap_idx] if cap_idx < len(captions) else f"圖 {cap_idx + 1}：[圖說待補]"
            cap_idx += 1
            cap_p = (
                '<w:p><w:pPr><w:spacing w:before="40" w:after="40" w:line="320" w:lineRule="exact"/>'
                '<w:ind w:left="0"/><w:jc w:val="center"/></w:pPr>'
                + render_runs(cap.strip(), sz_half_pt=24)
                + "</w:p>"
            )
            cap_tcs.append(
                f'<w:tc><w:tcPr><w:tcW w:w="{col_w}" w:type="dxa"/><w:vAlign w:val="center"/>'
                '<w:shd w:val="clear" w:color="auto" w:fill="FAFAFA"/></w:tcPr>'
                f"{cap_p}</w:tc>"
            )
        tr_xml.append(
            '<w:tr><w:trPr><w:trHeight w:val="2800" w:hRule="atLeast"/><w:cantSplit/></w:trPr>'
            + "".join(img_tcs)
            + "</w:tr>"
        )
        tr_xml.append(
            "<w:tr><w:trPr><w:cantSplit/></w:trPr>" + "".join(cap_tcs) + "</w:tr>"
        )
    return (
        "<w:tbl>"
        f'<w:tblPr><w:tblStyle w:val="TableGrid"/><w:tblW w:w="{CONTENT_WIDTH_TWIPS}" w:type="dxa"/>'
        '<w:jc w:val="center"/><w:tblLayout w:type="fixed"/></w:tblPr>'
        f"<w:tblGrid>{grid}</w:tblGrid>"
        f"{''.join(tr_xml)}"
        "</w:tbl>"
    )


def parse_table_row(line: str) -> list[str]:
    stripped = line.strip()
    if stripped.startswith("|"):
        stripped = stripped[1:]
    if stripped.endswith("|"):
        stripped = stripped[:-1]
    return [c.strip() for c in stripped.split("|")]


def is_separator_row(line: str) -> bool:
    cells = parse_table_row(line)
    return bool(cells) and all(re.fullmatch(r":?-{2,}:?", c.replace(" ", "")) for c in cells)


def markdown_to_body_elements(md_text: str) -> str:
    lines = md_text.splitlines()
    blocks: list[str] = []
    i = 0
    closing_seen = False

    while i < len(lines):
        raw = lines[i]
        s = raw.strip()
        if not s:
            i += 1
            continue

        # Markdown pipe table
        if "|" in s and i + 1 < len(lines) and is_separator_row(lines[i + 1]):
            table_rows = [parse_table_row(s)]
            i += 2
            while i < len(lines) and "|" in lines[i] and lines[i].strip().startswith("|"):
                table_rows.append(parse_table_row(lines[i]))
                i += 1
            blocks.append(make_markdown_table(table_rows))
            continue

        # Photo placeholder box: [PHOTO:RxC | cap1 | cap2]
        pm = PHOTO_RE.match(s)
        if pm:
            r_cnt = int(pm.group(1))
            c_cnt = int(pm.group(2))
            cap_str = pm.group(3) or ""
            caps = [x.strip() for x in cap_str.split("|") if x.strip()] if cap_str else []
            blocks.append(make_photo_table(r_cnt, c_cnt, caps))
            i += 1
            continue

        # Closing block (> 謹陳 / > 受文機關)
        if s.startswith(">"):
            text = s.lstrip(">").strip()
            extra = "" if not closing_seen else '<w:spacing w:before="0" w:after="0" w:line="520" w:lineRule="exact"/>'
            blocks.append(make_paragraph(text, style_id="Closing", extra_ppr=extra))
            closing_seen = True
            i += 1
            continue

        # Headings # .. #####
        hm = re.match(r"^(#{1,5})\s+(.*)$", s)
        if hm:
            lvl = len(hm.group(1))
            text = hm.group(2).strip()
            text = MANUAL_PREFIX_PATTERNS[lvl].sub("", text)
            blocks.append(make_paragraph(text, style_id=f"Heading{lvl}"))
            i += 1
            continue

        # Bullet item (- or *)
        bm = re.match(r"^[-*]\s+(.*)$", s)
        if bm:
            blocks.append(
                make_paragraph(
                    "・" + bm.group(1).strip(),
                    style_id="Normal",
                    extra_ppr='<w:ind w:left="847" w:hanging="280"/>',
                )
            )
            i += 1
            continue

        # Plain paragraph
        blocks.append(make_paragraph(s, style_id="Normal"))
        i += 1

    return "\n    ".join(blocks)


def update_header_title(header_xml_bytes: bytes, new_title: str) -> bytes:
    """Replace the title text before '第' in header1.xml while preserving images and dynamic fields."""
    text = header_xml_bytes.decode("utf-8")
    # Match the text run containing '...第' right before the PAGE field
    pat = re.compile(r"(<w:t(?:\s+xml:space=\"preserve\")?>)([^<]*?)(?:　+| +)?第(</w:t>)")
    if pat.search(text):
        replacement = f"\\g<1>{escape(new_title)}　　第\\g<3>"
        updated = pat.sub(replacement, text, count=1)
        return updated.encode("utf-8")
    return header_xml_bytes


def extract_sect_pr(doc_xml_bytes: bytes) -> str:
    """Extract the <w:sectPr> block from the template's word/document.xml."""
    text = doc_xml_bytes.decode("utf-8")
    m = re.search(r"(<w:sectPr\b[\s\S]*?</w:sectPr>)", text)
    if m:
        return m.group(1)
    return (
        '<w:sectPr>'
        '<w:pgSz w:w="11906" w:h="16838"/>'
        '<w:pgMar w:top="1440" w:right="1080" w:bottom="1440" w:left="1080" w:header="720" w:footer="720" w:gutter="0"/>'
        '</w:sectPr>'
    )


def build_docx(input_md: Path, output_docx: Path, template_path: Path, header_title: str | None) -> None:
    if not input_md.is_file():
        raise FileNotFoundError(f"找不到輸入草稿檔案：{input_md}")
    if not template_path.is_file():
        raise FileNotFoundError(f"找不到 Word 範本檔案：{template_path}")

    md_text = input_md.read_text(encoding="utf-8")
    body_xml = markdown_to_body_elements(md_text)

    output_docx.parent.mkdir(parents=True, exist_ok=True)

    with zipfile.ZipFile(template_path, "r") as zin, zipfile.ZipFile(
        output_docx, "w", compression=zipfile.ZIP_DEFLATED
    ) as zout:
        sect_pr = extract_sect_pr(zin.read("word/document.xml"))
        new_doc_xml = (
            '<?xml version="1.0" encoding="UTF-8" standalone="yes"?>\n'
            '<w:document xmlns:w="http://schemas.openxmlformats.org/wordprocessingml/2006/main" '
            'xmlns:r="http://schemas.openxmlformats.org/officeDocument/2006/relationships">\n'
            "  <w:body>\n"
            f"    {body_xml}\n"
            f"    {sect_pr}\n"
            "  </w:body>\n"
            "</w:document>\n"
        ).encode("utf-8")

        for item in zin.infolist():
            data = zin.read(item.filename)
            if item.filename == "word/document.xml":
                zout.writestr(item, new_doc_xml)
            elif item.filename == "[Content_Types].xml":
                ct = data.decode("utf-8").replace(TEMPLATE_CT, DOCUMENT_CT)
                zout.writestr(item, ct.encode("utf-8"))
            elif header_title and item.filename == "word/header1.xml":
                zout.writestr(item, update_header_title(data, header_title))
            else:
                zout.writestr(item, data)


def resolve_default_template() -> Path:
    env_tpl = os.environ.get("INVESTIGATION_REPORT_TEMPLATE", "").strip()
    if env_tpl:
        return Path(env_tpl)
    return Path(__file__).resolve().parent.parent / "assets" / "investigation-report-generic.dotx"


def main(argv: list[str] | None = None) -> int:
    parser = argparse.ArgumentParser(
        description="將 Markdown 偵查報告草稿轉為標準排版 Word (.docx) 檔案（零外部套件）。"
    )
    parser.add_argument("--input", "-i", required=True, type=Path, help="輸入 Markdown 草稿路徑")
    parser.add_argument("--output", "-o", required=True, type=Path, help="輸出 .docx 檔案路徑")
    parser.add_argument(
        "--template",
        "-t",
        type=Path,
        default=None,
        help="Word 範本 (.dotx/.docx) 路徑；未指定時優先讀環境變數 INVESTIGATION_REPORT_TEMPLATE，否則使用 Skill 內建通用範本",
    )
    parser.add_argument(
        "--header-title",
        default=None,
        help="選填：覆寫頁首報告標題（例如：偵辦詐欺車手案調查報告），保留原頁首圖片與動態頁碼",
    )
    args = parser.parse_args(argv)

    template_path = args.template if args.template is not None else resolve_default_template()
    try:
        build_docx(args.input.resolve(), args.output.resolve(), template_path.resolve(), args.header_title)
    except Exception as exc:
        print(f"[ERROR] 轉換失敗：{exc}", file=sys.stderr)
        return 1

    print(f"[OK] 已產出標準排版偵查報告：{args.output.resolve()}")
    print(f"     套用範本：{template_path.resolve()}")
    return 0


if __name__ == "__main__":
    raise SystemExit(main())
