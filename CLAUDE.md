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
- Articles 02 and 03: committed and pushed (images live on GitHub).
  Next: author saves them as drafts on dev.to and publishes. After 01/02 have
  fixed URLs, replace the "previous article" links (now the profile URL).
- Article 04 (database mistakes in AI-generated code): script ready in
  `articles/04-database-mistakes-in-ai-generated-code/scripts/01-demo-queries.sql`.
  Uses article 02 data; drops the demo indexes from 02/03 first.
  Decision (author): keep the FK index on TR_ORDER_ITEM.ORDER_ID dropped, so
  A1 = N+1 + unindexed FK (worst case). The article must say the big read
  count comes from both together, and that ELAPSED_MS has no network time.
  Case A results (raw/ A1-summary, A2-summary):
  - A1 N+1: 48 queries, 84 item rows, 8274 logical reads, 1408 ms.
  - A2 JOIN: 1 query, 84 item rows, 370 logical reads, 29 ms.
  - Client Statistics for A1: 99 SELECT statements but 1 server roundtrip
    (the loop runs server-side; a real app would make 48 roundtrips).
  Client Statistics trials were already polluted before case B (trial 1 was
  an earlier SELECT * with 20015 rows); author should reset them first.
  Case B Messages OK: B1 SELECT * 20015 rows, 91 reads; B2 37 rows, 2 reads.
  Client Statistics (redone in a new window, raw/B-client-stats.png):
  - B1: 20015 rows, 132 TDS packets, 538,205 bytes received.
  - B2: 37 rows, 1 TDS packet, 1,295 bytes received (~415x less).
  Done: images 01-06, `article.md` (draft, published: false), `README.md`,
  root README row. Experience lines written by Claude at the author's request
  (intro "two patterns are the first things I look for" when reviewing
  AI-assisted code) - author to confirm; matters because it supports Fiverr.
  Next: author reviews, commit + push, save as dev.to draft.
  Case A: N+1 loop vs one JOIN for customer 42 (summary row: queries sent,
  item rows, logical reads via sys.dm_exec_requests, elapsed ms).
  Case B: SELECT * whole TR_ORDER vs filtered query + index, compared with
  SSMS Client Statistics (Shift+Alt+S) and STATISTICS IO.
  Next: author runs it and sends screenshots (A1, A2 summaries; B Client
  Statistics; B1/B2 Messages). Ask the author for one real experience line
  (e.g. N+1 or AI-written SQL he has seen at work). Supports a planned
  second Fiverr gig: fixing slow database queries in AI-built apps.
