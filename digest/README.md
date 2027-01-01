# 從本機快照產生候選清單

在倉庫根目錄執行（範例使用既有的 `target/`）：

```sh
printf '%s\n' 'target/digest-samples/latest.json' '2026-12-31' > target/digest-request.txt &&
  (cd digest && BLOOD_OFFLINE=1 blood run)
```

Blood 0.0.30 的 `std.os.args()` 需要 `.Env`。此套件只授予 `.Fs`，所以用 `target/digest-request.txt` 傳入兩行文字：第一行是快照路徑（相對於倉庫根目錄或絕對路徑），第二行是臺灣日期 `YYYY-MM-DD`。要重跑同一組輸入，在 `digest/` 執行 `BLOOD_OFFLINE=1 blood run` 即可。多組輸入請依序執行，避免同時改寫參數檔。

輸出為 `target/digest-work/candidates-YYYY-MM-DD.json`，同日重跑會取代舊檔。`startUtc` 含起點，`endUtc` 不含終點。`counts.steps` 依序對應 `candidates.py` 第 1 至 9 步，`counts.smallPool` 是 B 取前 15 名之前的筆數。A、B 可重複入選；`C.repos` 和 `C.releases` 依快照順序排列。

輸入沿用 Blood Watch 快照格式：時間是固定寬度的 UTC 字串，`owner` 是 GitHub 的 ASCII 帳號。`commit` 只輸出前 8 碼，`license` 未提供時為 JSON `null`，`description` 保留原文，空值輸出空字串。

在 `digest/` 執行 `BLOOD_OFFLINE=1 blood test`。測試只使用假資料與記憶體檔案系統。
