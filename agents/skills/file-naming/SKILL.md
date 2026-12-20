---
name: file-naming
description: Names, renames and files documents by the user's naming rule (DATE_issuer_type_subject.ext for files kept, NAME_type_target_DATE.ext for files sent) and folder tree. Use when creating, saving, renaming or sorting files, choosing where a file goes, or when the user mentions file names, a messy folder, Downloads, admin papers or scans.
---

# File naming and filing

## The rule

**Files the user keeps:** `DATE_issuer_type_subject.ext`

**Files the user sends to someone** (CV, cover letter, signed form): `NAME_type_target_DATE.ext`,
where `NAME` is the user's `surname-firstname`. It is in the `FNAME_SELF` environment variable; if
that is empty, ask.

- Characters: lowercase `a-z`, digits, `-` between the words of a field, `_` between fields, one `.`
  before the extension. No spaces, capitals or accents (`é` becomes `e`, `œ` becomes `oe`).
- `DATE` is ISO: `YYYY-MM-DD`, or `YYYY-MM`, or `YYYY`. It is the document's own date (issue date,
  or the period it covers), never the day it was downloaded.
- `issuer` is who produced the document, in one short word or a few joined by `-`: `dgfip`,
  `edf`, `university`, `landlord`.
- `type` comes **only** from [types.txt](types.txt). If none fits, ask the user instead of inventing one.
- `subject` is optional: one to four words that tell two documents of the same kind apart.
- Versions: `_v02`, `_signed`. Never `final`, `new`, `copy` or `(1)`.

Examples:

```text
2026-04-15_dgfip_tax-notice_income-2025.pdf
2026-11_university_payslip.pdf
2026-12-03_edf_invoice_electricity.pdf
surname-firstname_cover-letter_lab-postdoc_2026-12-10.pdf
```

Three exceptions:

- **Series:** in a folder that is itself a series (a course, thesis chapters), an ordinal replaces
  the date: `03_attention_slides.pdf`.
- **Living documents**, edited over time (a guide, a plan): no date; the folder's git history is
  the version: `homelab-guide.md`.
- **Code and photos** keep their own conventions: a repository's files follow its language;
  photos keep the camera's names inside dated folders (`photos/2026/2026-12-02_lyon/`).

## The tree

```text
~/code/<repo>/            git repositories, kebab-case names
~/Documents/
   10-thesis/  20-papers/  30-teaching/  40-admin/  90-archive/
~/Documents/40-admin/
   10-identity/  20-tax/  30-bank/  40-health/  50-housing/
   60-work/  70-insurance/  80-finances/  85-education/  90-archive/
~/ai/<topic>/             agent projects: AGENTS.md, memory/, inputs/, outputs/, sessions/
~/Downloads/              an inbox, emptied regularly
```

`90-archive/` holds whole folders that are finished, under their own names.

In `40-admin/`, files sit directly in their category, with no subfolders: what a subfolder would
say goes into the name. `80-finances/` holds balance sheets and income statements (account
statements and bank details go to `30-bank/`); `85-education/` holds enrolment certificates,
diplomas and transcripts.

## How to work

1. Never open or read files under `~/Documents/40-admin/` (personal administration): there, work
   from the file names and what the user tells you. Exception: a folder of it the user gave you
   for this session (`ocode --add-dir`), which you may read.
2. Propose before acting: a table `current name → new name → folder`, with every field you were
   not sure of marked `?`. Ask for the missing fields.
3. Rename only after the user agrees, with `mv -n` (it never overwrites), one file per command,
   and report any file that could not be moved.
4. To check a folder afterwards, the user has `namecheck DIR` in the shell.
