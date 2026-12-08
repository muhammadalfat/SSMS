# Project notes for Claude

This repo holds the companion files for an SQL Server / SSMS article series published on dev.to (https://dev.to/alfat_dev).
The author is a system analyst. Talk to him in Indonesian; write articles, code comments and READMEs in English.

## Repo structure
- `database/TEST_DB_setup.sql` — sample database shared by every article (online game store, fictional data)
- `articles/NN-slug/` — one folder per article:
  - `article.md` — the dev.to article (Markdown with dev.to front matter)
  - `README.md` — short summary of the article and the queries it uses
  - `images/` — screenshots, numbered in the order they appear (`01-...png`, `02-...png`)
  - `scripts/` — extra SQL used only by that article
- Root `README.md` lists all articles; add a row when a new article is added.

## Conventions
- SQL Server, schema `dbo`. Object names UPPERCASE with underscores.
- Master tables `MS_`, transaction tables `TR_`, views `VW_`, functions `FN_`, procedures `USP_`.
- Constraints/indexes: `PK_`, `FK_`, `UQ_`, `CK_`, `DF_`, `IX_` + table + column(s).
- Scripts must be safe to re-run.
- Keep code lines under ~70 characters so dev.to code blocks don't scroll.

## Article style
- Compact and to the point: short intro, no filler, tables for lists of shortcuts/options.
- Base explanations on the author's real SSMS results (plans, logical reads), never invented numbers.
- Keep a sentence or two of the author's real experience; ask him rather than inventing it.
- Images in articles use raw GitHub URLs:
  `https://raw.githubusercontent.com/muhammadalfat/SSMS/main/articles/<folder>/images/<file>.png`
- Front matter `published: true` on articles that are already live; pasting `false` unpublishes them.

## Screenshots
- Crop to the relevant area only.
- Before publishing, hide server IP addresses, login names, and any database names other than TEST_DB.

## Status
- Article 01 (getting started with SSMS): published.
- Article 02 (reading execution plans): all screenshots done, unredacted copies in
  `articles/02-reading-execution-plans/raw/` (git-ignored). Data: ~60k rows.
  Author's real results (focus of the article is before/after only):
  - Case 1 (STATUS + June 2026): 1A Clustered Index Scan, 91 logical reads,
    Missing Index hint (Impact 78.4345), 37 actual of 175 est. rows -> 1C Index Seek, 3 reads.
  - Case 2 (+ CUSTOMER_ID): 2A optimizer ignored the new index (no Key Lookup shown),
    Clustered Index Scan, 91 reads -> 2C with INCLUDE: Index Seek, 2 reads.
    Tooltip (2A scan): Actual Rows Read 20015 vs 37 returned.
  - Case 3 (YEAR/MONTH vs range): 3A Index Scan, 46 reads, 92% batch cost,
    794 of 1177 est. -> 3B Index Seek, 5 reads, 8%, 794 of 781 est.
  - Dates use CAST(... AS DATETIME2(0)); plain string literals caused extra
    Constant Scan/Merge Interval operators in the seek plan.
  Done: cropped images 01-07 in `images/`, `article.md` (draft, published: false),
  `README.md`, root README row. Experience lines: author's own line from article 01
  (Ctrl+M during performance testing), the real CAST/date issue, plus two general
  lines Claude wrote at the author's request (intro "three patterns", case 3
  "rewrite as a range") - author to confirm they fit his work.
- Article 03 (reading JOINs in execution plans): script ready in
  `articles/03-reading-joins-in-execution-plans/scripts/01-demo-queries.sql`.
  Uses article 02 data. Story: FK TR_ORDER_ITEM.ORDER_ID has no index.
  Before (no index): 1A one customer, 2A cancelled orders. Fix: index on ORDER_ID.
  After: 1B (expect Nested Loops + Seek), 2B (expect Merge Join).
  Screenshots done, unredacted in `articles/03-.../raw/`. Author's results:
  - 1A (customer 42): Hash Match; TR_ORDER Index Seek 47 rows (2 reads);
    TR_ORDER_ITEM Clustered Index Scan 40021 rows, 171 reads; Workfile/Worktable
    lines; Missing Index Impact 98.0876; 84 of 94 est. rows.
  - 2A (CANCELLED): Hash Match; both Clustered Index Scans; TR_ORDER 1001 rows,
    91 reads; TR_ORDER_ITEM 171 reads; Missing Index Impact 15.5361; 2002 rows.
  - 1B: Nested Loops + Index Seek on items; items Scan count 47, 116 reads
    (one seek per order); orders 2 reads; no Worktable.
  - 2B: Merge Join; items nonclustered Index Scan 156 reads; orders 91 reads;
    no Worktable; Missing Index Impact 21.4032 (on TR_ORDER).
  Gains are modest (171->116, 171->156): article focus is the join choice.
  Done: images 01-06, `article.md` (draft, published: false), `README.md`,
  root README row. Experience line written by Claude at the author's request:
  "foreign keys without an index are one of the first things I check".
  Next: author reviews articles 02 and 03, then commit + push, then publish.
  Next: author reviews the draft, then commit + push (images must be on GitHub
  before the raw URLs work), then publish on dev.to.
