# 從本機快照產生候選清單

在倉庫根目錄執行（範例使用既有的 `target/`）：

```sh
printf '%s\n' 'target/digest-samples/latest.json' '2026-12-31' > target/digest-request.txt &&
  (cd digest && BLOOD_OFFLINE=1 blood run)
```

Blood 0.0.30 的 `std.os.args()` 需要 `.Env`。此套件只授予 `.Fs`，所以用 `target/digest-request.txt` 傳入兩行文字：第一行是快照路徑（相對於倉庫根目錄或絕對路徑），第二行是臺灣日期 `YYYY-MM-DD`。要重跑同一組輸入，在 `digest/` 執行 `BLOOD_OFFLINE=1 blood run` 即可。多組輸入請依序執行，避免同時改寫參數檔。

輸出為 `target/digest-work/candidates-YYYY-MM-DD.json`，同日重跑會取代舊檔。`startUtc` 含起點，`endUtc` 不含終點。`counts.steps` 依序對應 `candidates.py` 第 1 至 9 步，`counts.smallPool` 是 B 取前 15 名之前的筆數。A、B 可重複入選；`C.repos` 和 `C.releases` 依快照順序排列。

輸入沿用 Blood Watch 快照格式：時間是固定寬度的 UTC 字串，`owner` 是 GitHub 的 ASCII 帳號。`commit` 只輸出前 8 碼，`commitSha` 保留完整 SHA，`license` 未提供時為 JSON `null`，`description` 保留原文，空值輸出空字串。

在 `digest/` 執行 `BLOOD_OFFLINE=1 blood test`。測試只使用假資料與記憶體檔案系統。

## 抓取候選倉庫 README

`readmes/` 是獨立的 Blood 0.0.30 套件。從倉庫根目錄執行：

```sh
(cd digest/readmes && BLOOD_OFFLINE=1 blood run)
```

`BLOOD_OFFLINE=1` 限制 Blood 工具鏈下載相依套件；執行中的抓取程式仍會連線。它只用 `target/digest-request.txt` 的第二行日期讀取 `target/digest-work/candidates-YYYY-MM-DD.json`。若舊清單沒有 `commitSha`，先重新執行篩選。

依序處理 A、B、C.repos，重複的倉庫只處理一次。對每個倉庫用完整 SHA 請求 GitHub 的 Git Trees 與 README API，前一個請求完成後至少等 1 秒才發下一個。無 token、不跟隨重新導向、不重試。遇到 HTTP 403、429 或額度用完就停止。根目錄回傳 404 時，該倉庫或 commit 可能已無法存取，會單獨回報。

輸出在 `target/digest-work/readmes-YYYY-MM-DD/`：

- `owner__repo.files.txt`：每行一個根目錄名稱，反斜線與換行字元會跳脫。
- `owner__repo.md`：未經解析的 README 前 30,000 個位元組，最後一個 UTF-8 字元可能不完整。內容來自外部，不可信任。
- `owner__repo.missing.txt`：根目錄可讀但 README 回傳 404 時，記錄倉庫與 SHA。

重跑逐檔略過已存在的結果，包括 404 記錄。快取以日期和倉庫名稱區分；若要改用同一天的另一份快照且 commit 有變更，請先移走該日的舊輸出目錄。

篩選套件只有 `.Fs`。抓取套件需要 `.Fs`、`.Stdio`，以及 Blood 官方 `http` 套件要求的 `.Clock`、`.Net`、`.Random`、`.Process` 和 `.Scheduler`。`.Net` 無法在套件權限中限定主機；程式只建構 `https://api.github.com` URL，使用 Blood 的 `tls.Unaudited` 實作與系統信任根。未授予 `.Env` 或 FFI。

在 `digest/readmes/` 執行 `BLOOD_OFFLINE=1 blood test`；使用 `http.Client.Stub`、虛擬時鐘與記憶體檔案系統，不會連線。
