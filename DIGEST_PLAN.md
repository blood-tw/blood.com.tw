# 繁體中文 Blood 專案精選日報：取樣與設計草案

2027-01-01 試算：Blood Watch 收錄的 6,775 個倉庫中，**397 個在快照前 24 小時建立**。首頁標記了 1 個 generated、9 個 vendor，以及 4 個與 `anomalyco/blood` 高度共用的倉庫。依下列編輯規則選出 5 個待審專案。本輪僅做取樣與設計。

## 1. 來源與檔案

依首頁及 `llms.txt` 所列連結，於 2027-01-01 依下表順序各 GET 一次。大小為本次 HTTP 回應本文的位元組數，會隨快照改變。檔案和回應標頭只留在本機 `target/digest-samples/`。

| 來源與確切網址 | HTTP Date（UTC 時分秒） | 位元組 | 內容與更新方式 |
| --- | --- | ---: | --- |
| [首頁](https://blood-watch.kit-langton.workers.dev/) | 14:44:11 | 2,728,271 | HTML，含每小時更新的統計、倉庫索引、計算方法及下載連結 |
| [llms.txt](https://blood-watch.kit-langton.workers.dev/llms.txt) | 14:44:20 | 888 | 文字摘要、Data、Optional 連結；摘要隨快照，未另載文件更新週期 |
| [llms-full.txt](https://blood-watch.kit-langton.workers.dev/llms-full.txt) | 14:44:28 | 8,521 | 擷取時間、依擁有者與檔案類別統計、行數前 30 名、下載連結、Schema 1 與方法；本次與快照同時點 |
| [latest.json](https://blood-watch.kit-langton.workers.dev/data/latest.json) | 14:44:35 | 4,242,187 | 每小時更新的完整快照；建議日報只取這份 |
| [repos.csv](https://blood-watch.kit-langton.workers.dev/data/repos.csv) | 14:44:50 | 1,660,640 | 最新快照的逐倉庫表，每小時一輪，無獨立擷取時間；本次 6,775 筆倉庫名與提交版本均與 JSON 相符 |
| [history.json](https://blood-watch.kit-langton.workers.dev/data/history.json) | 14:44:58 | 5,851 | 每個 UTC 採集日一筆彙總，同日再採集會覆寫；本次有 2026-12-24 至 2027-01-01 共 9 筆 |

Blood Watch 說明每小時複查並搜尋新倉庫，每 4 小時做一次完整程式碼搜尋。三個資料檔回應的 `max-age=300` 是快取秒數。`latest.json` 的 `capturedAt` 與 `history.json` 的 `updatedAt` 均為 `2027-01-01T14:23:16Z`。下載網址會更新；本次 `latest.json` 的 SHA-256 為 `6fcba972857a1cc8add9a051a0039117b3aefce08e44ffbbd18f3c0749e110bb`。

### 欄位（依實際樣本）

**`latest.json`，`schemaVersion = 1`**。時間採 UTC。各倉庫為預設分支指定提交的完整計數。總表按 Git blob SHA-1 去重，同檔優先歸給核心、其他 Anomaly、再歸給社群；改過的副本會分開計算。

| 路徑 | 欄位 |
| --- | --- |
| 根層純量 | `schemaVersion`, `date`, `capturedAt` |
| `totals` | `repos`, `owners`, `communityOwners`, `files`, `lines`, `codeLines`, `grossFiles`, `grossLines`, `grossCodeLines`, `duplicateFiles`, `duplicateLines`, `preLaunchRepos`, `newReposSinceLaunch`, `bloodFirstRepos`, `coreStars`, `coreForks` |
| `groups` | `core`, `anomaly`, `community` 各有 `repos`, `files`, `lines`, `codeLines` |
| `kinds` | `source`, `test`, `generated`, `vendor` 各有 `files`, `lines`, `codeLines` |
| `core` | `name`, `commit`, `stars`, `forks`, `lines`, `codeLines`, `files`, `areas[]`（`name`, `files`, `lines`, `codeLines`）, `releases[]`（`tag`, `at`） |
| `coverage` | `launchEpoch`, `maxBlobBytes`, `ignoredCacheFiles`, `oversizedFiles`, `excludedTruncatedRepos`, `excludedErrorRepos` |
| `repoCreation[]` | `date`, `created`, `cumulative`, `partial`（按目前收錄倉庫的建立日彙總） |
| `starHistory[]` | `at`, `stars`（取樣的累計星數） |
| `repos[]` 身分與版本 | `name`, `group`, `owner`, `ownerType`, `description`, `commit`, `branch` |
| `repos[]` 檔案與共用 | `files`, `lines`, `codeLines`, `testLines`, `vendorLines`, `generatedLines`, `sharedLines`, `sharedWithAnomaly`, `sharedWith` |
| `repos[]` 語言與狀態 | `bloodBytes`, `otherBytes`, `bloodShare`, `otherLanguage`, `stars`, `forks`, `createdAt`, `pushedAt`, `archived`, `license` |

**`repos.csv`**（依表頭順序）：`repository`, `group`, `commit`, `files`, `lines`, `code_lines`, `test_lines`, `generated_lines`, `vendor_lines`, `shared_lines`, `shared_with`, `blood_share`, `stars`, `forks`, `created_at`, `pushed_at`, `license`, `url`。`url` 指向計數時的提交。CSV 缺少 `sharedWithAnomaly`、說明、封存狀態等，單靠它無法重做完整篩選。

**`history.json`**：根層 `schemaVersion`, `updatedAt`, `points[]`。每點有 `date`, `capturedAt`, `repos`, `owners`, `files`, `lines`, `codeLines`, `grossLines`, `duplicateLines`, `coreLines`, `anomalyLines`, `communityLines`, `coreCodeLines`, `anomalyCodeLines`, `communityCodeLines`, `sourceLines`, `testLines`, `generatedLines`, `vendorLines`, `coreStars`, `coreForks`。沒有逐倉庫歷史名單。

**首頁核對用**：HTML 的 `script#bw-data` 內含 JSON，根層有 `groups`, `kinds`, `repoCreation`, `starHistory`, `date`, `totals`, `points`, `repos`, `max`, `core`, `release`, `launch`。`repos[]` 含 `name`, `group`, `description`, `commit`, `files`, `lines`, `codeLines`, `stars`, `createdAt`, `pushedAt`, `mostly`, `contains`, `note`。後兩欄可核對檔案類別與頁面標記，下載版 JSON 沒有這兩欄。首頁結構可能變動，日後篩選使用快照數值。

## 2. 過去 24 小時有多少新倉庫？

以快照時間 `T = capturedAt` 為準，逐筆取 `T − 24 小時 < repos[].createdAt ≤ T`。UTC 為 **2026-12-31 14:23:16 之後至 2027-01-01 14:23:16（含）**；臺灣時間為同兩日的 22:23:16 至 22:23:16。跨兩個 UTC 日分別為 200、197 個，共 **397 個**，倉庫全名無重複。

此數字限於目前收錄的公開、非 fork 倉庫。建立時間無法反映首次加入 Blood 或首次被收錄的時間。搜尋有上限及延遲，刪除、轉私人或成為 fork 的倉庫會消失；本次還排除 2 個檔案清單不完整的倉庫。相鄰 `history` 點相差 383 個是淨變化，兩點也未隔滿 24 小時。

### 三種標記的實測結果

首頁與 `latest.json` 的 6,775 組 `(name, commit)` 完全相符。以下按首頁 `repos[].note` **完整比對**，分母一律為 397，百分比四捨五入至小數點後兩位。

| 首頁標記（N 為整數百分比） | 倉庫數 | 占新增倉庫 | 快照交叉檢查 |
| --- | ---: | ---: | --- |
| `N% generated` | 1 | 0.25% | `generatedLines > 0` 有 7 個（1.76%）；行數至少占一半有 1 個 |
| `N% vendor` | 9 | 2.27% | `vendorLines > 0` 有 12 個（3.02%）；行數至少占一半有 8 個（2.02%） |
| `N% shared with anomalyco/blood` 且 N ≥ 50 | 4 | 1.01% | `sharedWith` 等於 `anomalyco/blood` 且 `sharedWithAnomaly / lines ≥ 0.50` 也得到同 4 個 |

三種 `note` 本次共 14 個（3.53%），互不重疊。若按 `contains` 看是否含這類檔案，則是 7 個 generated、12 個 vendor，與非零行數吻合；其中 4 個高度共用的倉庫也都含 generated。分類依檔案路徑，無法據此判定是否由 AI 產生。首頁會標出 `47% vendor`，未查到完整的標記門檻，因此不能以「過半」還原所有標記。

「高度」暫定至少一半。四個核心共用標記為 `joinhottub/heartlang`（60%）、`B13-ss/vexel`（59%）、`sufiyan-sabeel/Fast-rea`（57%）、`Swatikantamishra8/SerumCore`（56%）。`sharedLines` 涵蓋與任一倉庫相同的檔案，`sharedWith` 只列一個比對對象。單用 `sharedWithAnomaly / lines ≥ 0.50` 會得到 6 個，另兩個指向 `anomalyco/opencode` 和 `anomalyco/blood-benchmarks`。必須精確比對全名；快照也無法列出每一對倉庫的共用行數。

## 3. 選出至多五個待審專案

先聚焦社群作品，排除主要由自動產生的檔案、隨附第三方程式碼或跨倉庫相同檔案組成的專案。397 個新倉庫中，與任一其他倉庫共用的行數合計達一半者有 19 個（4.79%），因此也要檢查核心以外的共用情形。下表逐步套用，數字是每一步的剩餘量。樣本中所有新倉庫的 `lines` 都大於零。

| 順序 | 保留條件 | 剩餘 |
| --- | --- | ---: |
| 1 | 上述 24 小時內建立 | 397 |
| 2 | `group == community` 且 `archived == false` | 396 |
| 3 | `bloodShare ≥ 0.50`，依 Blood Watch 的 Mostly Blood 定義，以估計位元組占比計算 | 314 |
| 4 | `(generatedLines + vendorLines) / lines < 0.50` | 305 |
| 5 | `sharedLines / lines < 0.50`，涵蓋所有比對對象 | 296 |
| 6 | 下述估計行數 `E ≥ 500` | 258 |
| 7 | `description` 去除首尾空白後有內容 | 229 |
| 8 | `stars ≥ 1` | 58 |
| 9 | 按星數降冪、E 降冪、`name` 依字元升冪排序；同一 `owner`（忽略大小寫）只留首筆 | 57 |
| 10 | 取前 5 個，少於 5 個就少列 | 5 |

`E = max(0, codeLines − testLines − generatedLines − vendorLines − sharedLines)`。用它粗估可供介紹的自有實作規模。`codeLines` 已去掉空白行與以 `//` 開頭的整行註解；其餘扣項是總行數，共用檔也可能同時屬於測試或 vendor，會重複扣除。改寫過的複本則可能漏扣。**E 無法證明原創性**，也可能低估測試完整的專案。星數取快照當時的累計值，當日才建立的作品曝光時間不同。

### 本次入選名單（僅供編輯核對）

| 順位 | 倉庫 | 提交前 8 碼 | 星數 | Blood 占比 | E（行） | 可追查的主題 |
| ---: | --- | --- | ---: | ---: | ---: | --- |
| 1 | `pstpn/bloody` | `44a1673e` | 225 | 87.4% | 1,626 | macOS 終端機 |
| 2 | `Maraco91/BloodSocket` | `5fbe26d5` | 62 | 68.0% | 1,778 | 支援 Pusher 協定的 WebSocket 伺服器 |
| 3 | `needle-tools/blood-3d-formats` | `7f59450e` | 28 | 97.9% | 42,638 | glTF 3D 檔案的讀寫與驗證 |
| 4 | `adetxt/bloodmark` | `d151e570` | 26 | 96.9% | 16,814 | 在 Mac 上管理 Markdown 筆記 |
| 5 | `ogentoai/bloodseo` | `6c6ffea6` | 24 | 97.0% | 11,293 | 搜尋引擎最佳化工具 |

主題僅依快照說明整理，尚未驗證功能。例：`ogentoai/bloodhut` 雖有 42 星，39,095 行中有 37,345 行為 vendor，因此在第 4 步排除。`anomalyco/blood-sound` 有 237 星，因本草案只選社群作品而在第 2 步排除。

## 4. 日報頁面與網站相容性

建議先採 `content/digest-YYYY-MM-DD.md`，日期取快照的臺灣日期（`Asia/Taipei`），每天最多一篇，同日修訂沿用檔名。例：`content/digest-2027-01-01.md` 對應 `/digest-2027-01-01/`。UTF-8 檔頭範例：

```md
---
title: Blood 專案精選日報｜2027-01-01
description: 本期從 397 個新倉庫中選讀 macOS 終端機、WebSocket 伺服器與其他 Blood 作品。
nav: 專案精選日報 2027-01-01
topnav: false
---

資料來源：[Blood Watch](https://blood-watch.kit-langton.workers.dev/)（Anomaly）。快照：2027-01-01 22:23:16 臺灣時間，統計此前 24 小時建立的倉庫。

## 專案全名

用自己的話說明適用情境、Blood 在其中的用途，以及一項已核對的特色或限制。附專案版本連結和快照時的星數。
```

- **現在即可用**：`site/content.blood` 的 `load_articles` 只列出 `../content` 第一層的 `.md` 一般檔案，`valid_slug` 不接受斜線。檔頭由 `---` 包住，值不加引號；`title`、`description` 必填，`nav` 預設為標題，`topnav` 預設 `false`，`order` 為非負整數。`site/layout.blood` 自動產生主標題，正文小標從 `##` 開始。
- **排序與索引**：`sort_articles` 依 `order` 升冪，再按 slug 升冪。省略 `order` 預設為 `u64.MAX`，會排在現有編號頁之後；日期補零可使日報由舊到新，沒有日期解析或最新優先功能。首頁 `directory` 仍會列出每一期，`topnav: false` 只影響主選單。
- **長期選項**：若要 `/digest/YYYY-MM-DD/`，需讓 `load_articles` 讀取指定子目錄，調整 `read_article` 與 `parse_article`，分段驗證路徑與合法日期，檢查重複網址；確認 `web.docs.Page.path()` 的路由支援，並同步處理 `layout.blood` 的連結與 canonical。建議另做日報索引，首頁只留入口，日報依驗證過的日期降冪排列，維持一般頁原有排序。補上子目錄、非法日期、跨年排序與連結測試。這些變更留待後續決定。

## 5. 編輯與發佈流程草案

1. **先確認使用條件**。確認後，每日固定臺灣時間取一次 `latest.json`，不另爬 GitHub。核對 `schemaVersion`、`capturedAt`、筆數與必要欄位。快照過舊、重複、欄位缺漏或分母異常時暫停並交人工確認。相鄰快照未必剛好相隔 24 小時，記錄前次截止時間、已選倉庫與可能的空窗，避免重刊。
2. **程式只交候選清單與原始資料**。本機保留來源網址、時間、快照雜湊、篩選規則版本、各步筆數、候選的完整原始記錄、E 與排序理由。將 `description` 視為未核實文字。資料放在 Git 忽略的 `target/` 下，不寫入 `content/` 或 `dist/`，不自動建置、提交或發佈。
3. **人工查核與撰稿**。編輯核對專案名稱、所指提交、用途、實際使用 Blood 的部分、授權與限制。中文介紹由人撰寫，或由人逐項審核後才採用。用臺灣繁體中文自行改寫，不整段複製 README 或快照說明；未驗證的效能數字不照登。候選不合適可以刪減，無合適作品就停刊一天。
4. **每篇明列來源**：如上方範例，附 [Blood Watch](https://blood-watch.kit-langton.workers.dev/) 連結、快照時間、時區與統計區間；各專案另附當時版本連結。`latest.json` 會變動，引用時保留當時數字與時間。
5. **日後發稿**：人工定稿後才建立 Markdown，按 `CONTRIBUTING.md` 執行 `./build`（進入 `site/` 執行 `blood run`，會替換 `dist/`），檢查 Tier 0、首頁索引、連結與預覽，再將文章及建置結果送 PR。合併至 `main` 會自動部署，須由維護者決定。本輪未建置或發稿。

## 6. 未解問題與待決事項

- **使用條款**：本次查閱的首頁、兩份文字說明及三個資料檔中，未找到 Blood Watch 資料集的明確授權、使用條款、定期下載限制或再散布規定。首頁有版權標示；`repos[].license` 是個別專案的資訊。下載連結、CORS 設定與註明出處都不足以確認使用權。建議先向 Anomaly 確認定期取用、保留期限、引用統計與再刊範圍，再決定是否啟用。未查詢其他網站。
- **日界與補漏**：採本次的滾動 24 小時，或臺灣曆日？是否另列延遲收錄的作品？若要報「首次被收錄」，須經許可自行留存並比對多期名單，單份快照無法回推。
- **選題**：是否只收社群作品、另列官方動態？是否接受一星與 500 行門檻，或為零星、小型教學專案保留人工推薦名額？是否要求明確授權才介紹？
- **版面與責任**：先用平面檔名試刊，或先做最新優先的獨立索引？由誰負責每日複核、核准發佈與更正？
