"""Dựng HO-SO.md thành trang HTML để mở bằng trình duyệt khi điền Play Console.

    python store/play/build_guide.py

Mỗi khung chữ có nút "Chép" và số ký tự (so với giới hạn nếu hồ sơ ghi), mỗi mục có ô đánh dấu đã xong
(trình duyệt nhớ). Chỉ hiểu phần Markdown mà HO-SO.md dùng: tiêu đề, đoạn, danh sách, bảng, khung chữ, chữ
đậm, mã và đường dẫn.
"""
import html
import re
import sys
from pathlib import Path

HERE = Path(__file__).resolve().parent
SOURCE = HERE / "HO-SO.md"
OUT = HERE / "huong-dan-ch-play.html"


def inline(text: str) -> str:
    """Định dạng trong dòng; đường dẫn tương đối (tới tệp trong repo) chỉ giữ chữ."""
    keep: list[str] = []

    def stash(fragment: str) -> str:
        keep.append(fragment)
        return f"\x00{len(keep) - 1}\x00"

    text = re.sub(r"`([^`]+)`", lambda m: stash(f"<code>{html.escape(m.group(1))}</code>"), text)

    def link(m: re.Match) -> str:
        label, url = m.group(1), m.group(2)
        if url.startswith("http"):
            return stash(f'<a href="{html.escape(url)}" target="_blank" rel="noopener">{html.escape(label)}</a>')
        return stash(html.escape(label))

    text = re.sub(r"\[([^\]]+)\]\(([^)]+)\)", link, text)
    text = re.sub(
        r"https?://[^\s)<>\"]+[^\s)<>\".,;:]",
        lambda m: stash(f'<a href="{m.group(0)}" target="_blank" rel="noopener">{html.escape(m.group(0))}</a>'),
        text,
    )
    text = html.escape(text, quote=False)
    text = re.sub(r"\*\*(.+?)\*\*", r"<strong>\1</strong>", text)
    text = re.sub(r"(?<![\w*])\*([^*\s][^*]*?)\*(?![\w*])", r"<em>\1</em>", text)
    return re.sub(r"\x00(\d+)\x00", lambda m: keep[int(m.group(1))], text)


def limit_from(context: str) -> int | None:
    """Giới hạn ký tự ghi ngay trước khung chữ: "(tối đa 80 ký tự)" hoặc "(436/500)"."""
    m = re.search(r"tối đa ([\d.]+) ký tự", context) or re.search(r"\(\d+/(\d+)\)", context)
    return int(m.group(1).replace(".", "")) if m else None


class Builder:
    def __init__(self) -> None:
        self.out: list[str] = []
        self.toc: list[tuple[str, str, int]] = []
        self.paste_count = 0
        self.section_open = False
        self.last_text = ""

    def slug(self) -> str:
        return f"muc-{sum(1 for *_, level in self.toc if level == 2) + 1}"

    def heading(self, level: int, title: str) -> None:
        if level == 1:
            self.out.append(f"<h1>{inline(title)}</h1>")
            return
        if level == 2:
            if self.section_open:
                self.out.append("</section>")
            ident = self.slug()
            self.toc.append((ident, title, 2))
            self.out.append(f'<section class="card" id="{ident}">')
            self.section_open = True
            self.out.append(
                f'<h2><label><input type="checkbox" data-done="{ident}"> <span>{inline(title)}</span></label></h2>'
            )
            return
        parent = next((t[0] for t in reversed(self.toc) if t[2] == 2), "muc-0")
        ident = f"{parent}-{sum(1 for t in self.toc if t[0].startswith(parent + '-')) + 1}"
        self.toc.append((ident, title, 3))
        self.out.append(
            f'<h3 id="{ident}"><label><input type="checkbox" data-done="{ident}"> <span>{inline(title)}</span></label></h3>'
        )

    def paste(self, code: str) -> None:
        self.paste_count += 1
        # Ghi chú phát hành: Play chỉ đếm chữ bên trong thẻ ngôn ngữ <vi-VN>...</vi-VN>.
        n = len(re.sub(r"</?[a-z]{2}-[A-Z]{2}>\n?|\n(?=</[a-z]{2}-[A-Z]{2}>)", "", code))
        cap = limit_from(self.last_text) or (500 if code.startswith("<vi-VN>") else None)
        over = cap is not None and n > cap
        count = f"{n}/{cap} ký tự" if cap else f"{n} ký tự"
        self.out.append(
            f'<div class="paste"><div class="bar"><span class="count{" over" if over else ""}">{count}</span>'
            f'<button type="button" class="copy">Chép</button></div>'
            f"<pre>{html.escape(code)}</pre></div>"
        )

    def table(self, rows: list[str]) -> None:
        cells = [[c.strip() for c in r.strip().strip("|").split("|")] for r in rows]
        head, body = cells[0], [r for r in cells[2:]]
        self.out.append('<div class="table"><table><thead><tr>')
        self.out.extend(f"<th>{inline(c)}</th>" for c in head)
        self.out.append("</tr></thead><tbody>")
        for r in body:
            self.out.append("<tr>" + "".join(f"<td>{inline(c)}</td>" for c in r) + "</tr>")
        self.out.append("</tbody></table></div>")

    def lists(self, items: list[tuple[int, int | None, str]]) -> None:
        """items: (thụt lề, số thứ tự hoặc None, chữ). Danh sách lồng nhau theo thụt lề; danh sách số bị khung
        chữ cắt ngang thì đếm tiếp từ số ghi trong hồ sơ."""
        stack: list[tuple[int, str]] = []
        for indent, number, text in items:
            tag = "ol" if number is not None else "ul"
            while stack and indent < stack[-1][0]:
                self.out.append(f"</li></{stack.pop()[1]}>")
            if not stack or indent > stack[-1][0]:
                start = f' start="{number}"' if number not in (None, 1) else ""
                self.out.append(f"<{tag}{start}>")
                stack.append((indent, tag))
            else:
                self.out.append("</li>")
            self.out.append(f"<li>{inline(text)}")
        while stack:
            self.out.append(f"</li></{stack.pop()[1]}>")

    def build(self, source: str) -> str:
        lines = source.splitlines()
        i = 0
        while i < len(lines):
            line = lines[i]
            if line.startswith("```"):
                block = []
                i += 1
                while i < len(lines) and not lines[i].startswith("```"):
                    block.append(lines[i])
                    i += 1
                self.paste("\n".join(block))
                i += 1
                continue
            if m := re.match(r"^(#{1,3}) (.*)", line):
                self.heading(len(m.group(1)), m.group(2).strip())
                self.last_text = m.group(2)
                i += 1
                continue
            if line.startswith("|"):
                rows = []
                while i < len(lines) and lines[i].startswith("|"):
                    rows.append(lines[i])
                    i += 1
                self.table(rows)
                continue
            if re.match(r"^\s*([-*]|\d+\.) ", line):
                items: list[tuple[int, int | None, str]] = []
                while i < len(lines) and lines[i].strip():
                    if m := re.match(r"^(\s*)([-*]|\d+\.) (.*)", lines[i]):
                        marker = m.group(2)
                        items.append((len(m.group(1)), int(marker[:-1]) if marker[0].isdigit() else None, m.group(3)))
                    elif items:
                        indent, number, text = items[-1]
                        items[-1] = (indent, number, text + " " + lines[i].strip())
                    i += 1
                self.lists(items)
                self.last_text = items[-1][2] if items else ""
                continue
            if not line.strip():
                i += 1
                continue
            para = []
            while i < len(lines) and lines[i].strip() and not re.match(r"^(```|#{1,3} |\||\s*([-*]|\d+\.) )", lines[i]):
                para.append(lines[i].strip())
                i += 1
            text = " ".join(para)
            self.out.append(f"<p>{inline(text)}</p>")
            self.last_text = text
        if self.section_open:
            self.out.append("</section>")
        return "\n".join(self.out)


PAGE = """<!DOCTYPE html>
<html lang="vi">
<head>
<meta charset="utf-8">
<meta name="viewport" content="width=device-width, initial-scale=1">
<title>Hướng dẫn điền Google Play · VinBS Kids</title>
<style>
  :root { --forest:#0f4d3b; --leaf:#1e8a63; --mint:#e3f1ea; --paper:#f4f7f5; --ink:#14231d; --muted:#5e6e68;
          --line:#e0e7e3; --sun:#ffc23d; --coral:#cf4636; }
  * { box-sizing:border-box; }
  body { margin:0; font:16px/1.6 system-ui,-apple-system,"Segoe UI",Roboto,sans-serif; color:var(--ink); background:var(--paper); }
  header.top { background:var(--forest); color:#fff; padding:22px 24px; position:sticky; top:0; z-index:5;
               display:flex; gap:16px; align-items:center; justify-content:space-between; flex-wrap:wrap; }
  header.top h1 { margin:0; font-size:21px; line-height:1.3; }
  header.top .sub { color:#cfe6dc; font-size:14px; }
  .progress { background:rgba(255,255,255,.15); border-radius:999px; padding:6px 14px; font-weight:600; white-space:nowrap; }
  .layout { display:grid; grid-template-columns:270px 1fr; gap:24px; max-width:1240px; margin:0 auto; padding:24px; }
  nav { position:sticky; top:100px; align-self:start; background:#fff; border:1px solid var(--line); border-radius:18px; padding:12px; max-height:calc(100vh - 124px); overflow:auto; }
  nav a { display:flex; gap:8px; align-items:flex-start; padding:8px 10px; border-radius:10px; color:var(--ink); text-decoration:none; font-size:14.5px; }
  nav a:hover { background:var(--mint); }
  nav a .tick { width:18px; flex:none; color:var(--leaf); font-weight:700; }
  nav a.done { color:var(--muted); }
  nav a.l3 { padding:5px 10px 5px 30px; font-size:13.5px; }
  main > h1 { display:none; }
  .intro { background:#fff; border:1px solid var(--line); border-radius:18px; padding:16px 22px; margin-bottom:20px; }
  .intro p { margin:6px 0; }
  section.card { background:#fff; border:1px solid var(--line); border-radius:20px; padding:6px 26px 18px; margin-bottom:20px; scroll-margin-top:110px; }
  section.card.done { opacity:.62; }
  h2 { font-size:21px; margin:16px 0 8px; }
  h3 { scroll-margin-top:110px; font-size:17.5px; margin:26px 0 6px; padding-top:14px; border-top:1px solid var(--line); }
  h2 label, h3 label { display:flex; gap:10px; align-items:center; cursor:pointer; }
  input[type=checkbox] { width:20px; height:20px; accent-color:var(--leaf); flex:none; }
  p { margin:10px 0; }
  ul, ol { padding-left:24px; margin:8px 0; }
  li { margin:4px 0; }
  a { color:var(--leaf); }
  code { background:var(--mint); color:var(--forest); padding:1px 6px; border-radius:6px; font-size:.92em; word-break:break-word; }
  .table { overflow-x:auto; margin:10px 0; }
  table { border-collapse:collapse; width:100%; font-size:15px; }
  th, td { border:1px solid var(--line); padding:8px 10px; text-align:left; vertical-align:top; }
  th { background:var(--paper); }
  .paste { border:1px solid #cfe0d7; border-radius:14px; margin:10px 0 16px; overflow:hidden; background:#fbfdfc; }
  .paste .bar { display:flex; justify-content:space-between; align-items:center; padding:6px 8px 6px 14px; background:var(--mint); }
  .count { color:var(--muted); font-size:13.5px; font-weight:600; }
  .count.over { color:var(--coral); }
  button.copy { font:inherit; font-weight:700; border:0; border-radius:10px; padding:6px 18px; background:var(--forest); color:#fff; cursor:pointer; }
  button.copy.ok { background:var(--leaf); }
  pre { margin:0; padding:12px 14px; white-space:pre-wrap; word-break:break-word; font:14px/1.55 ui-monospace,Consolas,monospace; max-height:420px; overflow:auto; }
  @media (max-width: 900px) { .layout { grid-template-columns:1fr; } nav { position:static; max-height:none; } }
  @media print { header.top, nav, button.copy { display:none; } .layout { display:block; } section.card { break-inside:avoid-page; } }
</style>
</head>
<body>
<header class="top">
  <div><h1>Hướng dẫn điền Google Play · VinBS Kids</h1>
  <div class="sub">Dựng từ HO-SO.md. Làm theo thứ tự; bấm “Chép” rồi dán vào ô tương ứng trên Play Console.</div></div>
  <div class="progress" id="progress"></div>
</header>
<div class="layout">
<nav id="toc">__TOC__</nav>
<main>
<div class="intro">
  <p><strong>Cách dùng:</strong> mở Play Console ở một tab, trang này ở tab khác. Mỗi khung xám có số ký tự
  (đỏ nếu quá giới hạn) và nút <strong>Chép</strong>. Xong mục nào thì tích ô ở tiêu đề mục đó; trình duyệt nhớ
  lại cho lần mở sau.</p>
  <p>Tài khoản thử cho người duyệt và khoá ký <strong>không</strong> nằm trong trang này: xem thư mục
  <code>C:\\Users\\Administrator\\quanlybe-keys</code>.</p>
</div>
__BODY__
</main>
</div>
<script>
  const key = 'vinbskids-play-guide:';
  const boxes = [...document.querySelectorAll('input[data-done]')];
  function refresh() {
    const sections = [...document.querySelectorAll('section.card')];
    let done = 0;
    sections.forEach(s => {
      const box = s.querySelector('h2 input');
      s.classList.toggle('done', box.checked);
      if (box.checked) done++;
    });
    boxes.forEach(b => {
      const link = document.querySelector(`nav a[href="#${b.dataset.done}"]`);
      if (link) { link.classList.toggle('done', b.checked); link.querySelector('.tick').textContent = b.checked ? '✓' : ''; }
    });
    document.getElementById('progress').textContent = `Đã xong ${done}/${sections.length} mục`;
  }
  boxes.forEach(b => {
    b.checked = localStorage.getItem(key + b.dataset.done) === '1';
    b.addEventListener('change', () => { localStorage.setItem(key + b.dataset.done, b.checked ? '1' : '0'); refresh(); });
  });
  document.querySelectorAll('button.copy').forEach(button => button.addEventListener('click', async () => {
    const text = button.closest('.paste').querySelector('pre').textContent;
    try { await navigator.clipboard.writeText(text); }
    catch (e) {
      const area = Object.assign(document.createElement('textarea'), { value: text });
      document.body.append(area); area.select(); document.execCommand('copy'); area.remove();
    }
    button.textContent = 'Đã chép'; button.classList.add('ok');
    setTimeout(() => { button.textContent = 'Chép'; button.classList.remove('ok'); }, 1500);
  }));
  refresh();
</script>
</body>
</html>
"""


def main() -> None:
    sys.stdout.reconfigure(encoding="utf-8")
    builder = Builder()
    body = builder.build(SOURCE.read_text(encoding="utf-8"))
    toc = "".join(
        f'<a href="#{ident}" class="l{level}"><span class="tick"></span><span>{inline(title)}</span></a>'
        for ident, title, level in builder.toc
    )
    OUT.write_text(PAGE.replace("__TOC__", toc).replace("__BODY__", body), encoding="utf-8")
    sections = sum(1 for *_, level in builder.toc if level == 2)
    print(f"{OUT} ({sections} mục, {len(builder.toc) - sections} mục con, {builder.paste_count} khung chữ)")


if __name__ == "__main__":
    main()
