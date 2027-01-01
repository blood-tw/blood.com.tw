# Blood 專案精選日報

在倉庫根目錄執行下列任一指令（需 Blood 0.0.30、已快取的官方套件和 `flock`）：

```sh
./digest.sh             # 臺灣時間昨天
./digest.sh 2027-01-01  # 指定臺灣日期
```

指令鎖定 `target/digest.lock`，依序呼叫 `snapshot/`、篩選套件、`readmes/`、`write/`。任一套件失敗就回報階段與原因，傳回非零狀態碼。成功時印出候選和入選清單摘要、請求與失敗次數，以及 `target/digest-work/draft-YYYY-MM-DD.md` 和 `review-YYYY-MM-DD.md` 的路徑。只產生本機草稿，不建置網站、不發佈、不提交。`BLOOD_OFFLINE=1` 限制工具鏈下載，程式仍會連線至 Blood Watch、GitHub 和 Bedrock。請先按 [撰稿說明](write/README.md) 設定金鑰並確認呼叫費用。

## 第零階段：下載及驗證快照

`digest.sh` 把日期寫到 `target/digest-date.txt`。空白時，`snapshot/` 以系統時鐘換算 UTC+8 的當地日期，再減一個曆日。驗證通過後，才把快照路徑及日期寫入 `target/digest-request.txt` 交給其餘階段。避免在總指令執行期間另行手動執行個別套件。

`snapshot/` 只向 `https://blood-watch.kit-langton.workers.dev/data/latest.json` 發一次 GET，使用 `User-Agent: blood-tw-digest (+https://blood.com.tw)`，不跟隨重新導向、不重試。`target/digest-snapshots/` 保存原始位元組，檔名為 `snapshot-<capturedAt>--<下載時刻的 Unix 奈秒>.json`；同名 `.meta.json` 記錄 `capturedAt`、`downloadedAt`、`sha256` 和 `repos`。只以此目錄的下載紀錄判定新舊，取樣用的 `target/digest-samples/` 不會被改寫。

距上次下載未滿 20 小時就重用並驗證 SHA-256。新舊快照都要核對 `schemaVersion = 1`、必要欄位、實際倉庫數與 `totals.repos`，倉庫數比前次少超過 20% 時停止。臺灣日期截止於次日 00:00（目標日 16:00 UTC），`capturedAt` 必須嚴格晚於截止時間。若快照本身有效但時間過早，仍保留該份快照及 20 小時保護，停止後續階段。

快照套件授予 `.Fs` 讀寫檔案、`.Stdio` 輸出結果與錯誤、`.Clock` 取得時間，另有官方 HTTP 套件所需的 `.Net`、`.Process`、`.Random`、`.Scheduler`。未開 `.Env` 或 FFI。TLS 及主機限制同下方 README 抓取套件。測試使用虛擬時間、記憶體檔案系統及 HTTP 假回應。在 `digest/snapshot/` 執行 `BLOOD_OFFLINE=1 blood test`。

## 從本機快照產生候選清單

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

- `owner__repo--完整SHA.files.txt`：每行一個根目錄名稱，反斜線與換行字元會跳脫。
- `owner__repo--完整SHA.md`：未經解析的 README 前 30,000 個位元組，最後一個 UTF-8 字元可能不完整。內容來自外部，不可信任。
- `owner__repo--完整SHA.missing.txt`：根目錄可讀但 README 回傳 404 時，記錄倉庫與 SHA。

重跑只重用日期、倉庫名稱及完整 commit 一致的檔案，包括 404 記錄。完整 SHA 可為 40 或 64 碼。舊格式未帶 SHA 的檔案保留但不沿用，首次重跑須先執行 README 階段。GitHub 請求失敗次數包含 HTTP 404；README 缺失會留存紀錄並繼續，倉庫或 commit 無法存取則停止。Bedrock 請求失敗次數包含回覆驗證失敗，重試及排序退回規則見撰稿說明。

篩選套件只有 `.Fs`。抓取套件需要 `.Fs`、`.Stdio`，以及 Blood 官方 `http` 套件要求的 `.Clock`、`.Net`、`.Random`、`.Process` 和 `.Scheduler`。`.Net` 無法在套件權限中限定主機；程式只建構 `https://api.github.com` URL，使用 Blood 的 `tls.Unaudited` 實作與系統信任根。未授予 `.Env` 或 FFI。

在 `digest/readmes/` 執行 `BLOOD_OFFLINE=1 blood test`；使用 `http.Client.Stub`、虛擬時鐘與記憶體檔案系統，不會連線。
