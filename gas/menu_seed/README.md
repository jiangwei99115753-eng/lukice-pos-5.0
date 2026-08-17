# Menu seed (flat sheet)

**Source of truth:** [`../MenuSeed.gs`](../MenuSeed.gs)

Sheet columns: `group` (大类) → `category` (二级) → `name` → `price` → `code` (编号，可空) → …

- Preferred: run `seedMenuFromPosSystem()` (full reset) or `normalizeMenuSheet()` (fill empty codes).
- Beverages upsert: `syncBeveragesMenu()`.
- Optional: import [`Menu_import.csv`](Menu_import.csv) into tab `Menu` (same headers).

Stale copies: [`_archive/`](_archive/).
