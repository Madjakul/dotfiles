---
name: studio
description: Makes and edits real files on the home server (the Tiny) - PowerPoint decks, Excel spreadsheets, Word documents, PDFs, LaTeX papers and Beamer slides, charts, diagrams, interactive web pages and React/JSX apps, 3D scenes, printable 3D models and CAD parts (STL, 3MF, STEP), image, audio and video conversions - then looks at them before handing them over. Use whenever the user wants a file, a deck, slides, a spreadsheet, a report to send, a dashboard, a visualisation, a 3D object, a converted or merged document, or wants one of these changed.
---

# Studio: make files on the Tiny

You write a script; it runs on the home server in a fresh container that has every tool below; its
files come back to this computer; the server keeps nothing. Never install these tools on this
computer, and never log in to the server yourself (`ssh tiny`) to do this work: the studio already
isolates the job, queues it and deletes it.

## How to run a job

- **With a shell** (Claude Code, Codex): write the script in a temporary folder, then

  ```sh
  studio -i data.csv -i old-deck.pptx -o ~/ai/TOPIC/outputs /path/to/build.py
  ```

- **In OpenCode:** the tool `studio_run` (script, lang, inputs, output_dir).

The contract:

| In the script | Meaning |
| --- | --- |
| `in/NAME` | each file you sent, under its own name (a folder keeps its structure) |
| `out/NAME` | a result: it lands in the output folder |
| `out/preview/NAME.png` | a picture for you to look at: it goes to a temporary folder, not to the results |

- The script is Python (`.py`), Node (`.mjs`) or shell (`.sh`). Other files it needs (a `.jsx`, a
  template) are sent with `-i` or written by the script itself.
- No network: data, images and fonts must be sent or made there. 4 GB of memory, 4 CPUs, 15 minutes,
  100 MB in, 200 MB out. One job at a time: do a whole build in one job, not ten small ones.
- Each job starts empty. To change a file, send it back with `-i`.
- A result whose name exists is saved as `NAME_v02`; `--force` replaces it. Use `--force` while you
  correct your own file, never on a file the user made.

## Where results go

The project's `outputs/` (the default when you are in it), or the folder the user named. Name files
with the `file-naming` skill. Delete your script from the temporary folder at the end, unless the
user would want to rebuild the file: then keep it beside the result.

## Always look before you hand over

1. Make the previews **in the same job** as the file (commands below).
2. Open the `preview:` pictures and look for: text cut off or overflowing, overlaps, empty or
   leftover placeholders, unreadable contrast, uneven margins, wrong numbers.
3. Correct and run again until a look finds nothing. Then say what you made and where it is, and
   what you did not check.

| Command | What it does |
| --- | --- |
| `render out/deck.pptx` | any Office file or PDF to pictures, one per page, plus a `-sheet.png` of all pages (`--dpi 130`, `--pages 3-5`) |
| `recalc out/book.xlsx --write` | computes every formula, lists the cells in error, stores the values |
| `bundle app.jsx out/app.html --title "T"` | JSX, TSX or JS and its imports to one self-contained page |
| `shot out/app.html` | opens a page in Chromium, takes a picture, lists its errors and anything it wants from the network (`--size 390x844` for a phone, `--full`, `--click SELECTOR`, `--wait 3000`, `--pdf out/app.pdf`) |
| `view3d out/part.step out/part.html` | a page to turn a 3D model around; prints its size and whether it is a closed solid |

They are shell commands: in Python, `subprocess.run(["render", "out/deck.pptx"], check=True)`.

## What to use

**Decks (.pptx).** New: `pptxgenjs` (Node) or `python-pptx`. Changing one: `python-pptx`, keeping its
layouts and fonts; fill the placeholders and delete the empty ones. One idea per slide, its
conclusion as the title; body text 16 pt or more; real charts (`addChart`, `chart_data`), not
pictures of them, so that the user can edit them. Vary the layouts; no line under titles.

**Spreadsheets (.xlsx).** `openpyxl` (the only one that edits a file; it drops what it does not know,
such as some charts and slicers: compare before and after) or `xlsxwriter` (new files, best charts). Numbers that depend on others are **formulas**,
never values computed in Python. Put assumptions in their own cells, labelled, with units. Freeze
the header, set column widths and number formats. Finish with `recalc FILE --write`, then `render`.

**Documents (.docx).** `docx` (Node) or `python-docx`, with real styles (Heading 1...), so that the
navigation pane and a table of contents work; `pandoc` from Markdown for plain ones.

**PDFs.** Made from scratch: `typst` (Python package: `typst.compile("a.typ", output="out/a.pdf")`,
good typography and equations, no packages from its website), a web page with `shot --pdf`, or
`reportlab`. Existing ones: `pypdf` and `qpdf` (merge, split, rotate, forms), `pdfplumber` (tables),
`pymupdf` (pictures, text positions), `tesseract -l fra+eng` (scans).

**LaTeX** (papers, Beamer, TikZ). Send the paper's folder and compile where its files are:
`cd in/PAPER && latexmk -pdf -interaction=nonstopmode -halt-on-error main.tex && cp main.pdf ../../out/`
(`-xelatex` or `-lualatex` instead of `-pdf` for system fonts). BibTeX, Biber, `chktex`, the ACL, ACM, IEEE
and NeurIPS kind of styles work when their `.sty` is in the folder. Report undefined references and
citations and overfull boxes from the log. This is TeX Live 2024; the user's Overleaf has 2026, and
is the reference for a submission. For a page with no `.tex` to keep, `typst` is faster.

**Charts and diagrams.** `matplotlib`, `seaborn`, `plotly` (`write_html(..., include_plotlyjs=True)`),
Graphviz `dot`; `mermaid`, `d3`, `recharts`, `chart.js` in a page.

**Web pages and apps.** One `.jsx` whose default export is the component, then `bundle`, then `shot`.
`react`, `recharts`, `d3`, `lucide-react`, `motion`, `mathjs`, `lodash`, `papaparse`, `marked`,
`katex`, `mermaid`, `tone` can be imported; Tailwind classes work. No `<script src="https://...">` and
no web fonts: the page must open offline. To use a small data file, send it and `import` it
(`.json`, `.csv` as text, images as data). Take a second picture at phone size.

**3D, to look at.** `three`, or `@react-three/fiber` with `@react-three/drei`, in a page, with
`OrbitControls`. Drei's `<Environment preset>` and `<Text>` default font load from the network: use
lights, or `RoomEnvironment` from `three/examples/jsm`. Look with `shot --wait 3000`.

**3D, a part to print or machine.** `cadquery` (millimetres): dimensions as named variables at the top
of the script, then solids, holes, `.edges("|Z").fillet(2)`. Export both
`cq.exporters.export(part, "out/part.step")` (exact, editable in any CAD program) and `"out/part.stl"`
(for the slicer). For printing: a flat face to lie on, walls of 1.2 mm or more, 0.2 to 0.3 mm of play
between parts that fit together, overhangs under 45 degrees; state the choices you made. Then
`view3d out/part.step out/part.html` and `shot`; it must say `watertight: yes`. Keep the script in the
output folder: it is the source of the part.

**3D, meshes.** Python `trimesh` with `manifold3d` (`a.difference(b)`, `a.union(b)`) and
`shapely` outlines extruded; export `.stl` or `.3mf` for printing (millimetres), `.glb` for the web.
Then `view3d` and `shot`. There is no Blender.

**Conversions.** `soffice --headless --convert-to pdf --outdir out in/a.docx`, `pandoc`, `ffmpeg`,
ImageMagick (`magick`), `rsvg-convert`.

Fonts: Liberation (Arial, Times, Courier widths), Carlito (Calibri), Caladea (Cambria), Inter,
JetBrains Mono, DejaVu, Noto with colour emoji. In Office files, name a font the user's computer has
(Arial, Calibri): the preview uses its equal-width twin.

## Example

```python
import subprocess
from openpyxl import Workbook
from openpyxl.styles import Font

wb = Workbook()
ws = wb.active
ws.title = "Budget"
ws.append(["Item", "Quantity", "Price (EUR)", "Total (EUR)"])
for r, (item, n, price) in enumerate([("Disk", 2, 310), ("Cable", 4, 9.5)], start=2):
    ws.append([item, n, price, f"=B{r}*C{r}"])
ws.append(["Total", None, None, "=SUM(D2:D3)"])
for c in ws[1] + ws[4]:
    c.font = Font(name="Calibri", bold=True)
ws.freeze_panes = "A2"
for col, width in zip("ABCD", (24, 10, 13, 13)):
    ws.column_dimensions[col].width = width
wb.save("out/2026-12_lab_report_disks.xlsx")
subprocess.run(["recalc", "out/2026-12_lab_report_disks.xlsx", "--write"], check=True)
subprocess.run(["render", "out/2026-12_lab_report_disks.xlsx"], check=True)
```

## When it fails

- `the Tiny cannot be reached`: say so and stop. Do not build the file with other tools here.
- `exit code` other than 0: nothing was saved; read the log above it, correct the script, run again.
- A refused file: hidden names, links, and agents' settings (`AGENTS.md`, `CLAUDE.md`) never come back.
- Private places (keys, `.env`, `~/Documents/40-admin`) are never sent: ask the user for a copy
  elsewhere.
- A tool that is missing: tell the user, who can add it to the image. Do not look for a way round.
