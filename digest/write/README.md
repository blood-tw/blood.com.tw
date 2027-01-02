# 用 Bedrock 產生 Blood 日報草稿

先執行篩選和 README 抓取，沿用 `target/digest-request.txt` 的快照路徑與臺灣日期。在 `digest/write/` 執行：

```sh
BLOOD_OFFLINE=1 blood test
BLOOD_OFFLINE=1 blood run
```

`BLOOD_OFFLINE=1` 只限制工具鏈下載。測試使用假回應；`blood run` 會實際呼叫 Bedrock 並產生費用。區域和模型在 `config.json`，提示詞在 `prompts/`。金鑰只從 `~/.config/blood-digest/env` 的 `AWS_BEARER_TOKEN_BEDROCK=` 行讀取，不要放進專案。

程式先核對快照時間、倉庫、星數與完整 commit，再逐一透過 Bedrock Converse API 送出各倉庫的快照欄位、根目錄及 README。A、B 重疊時只評估一次。每個倉庫最多呼叫兩次，HTTP 和內容驗證失敗共用一次重試額度，均計入失敗次數。重試仍遇 HTTP 錯誤會中止；重試後內容仍不合格則略過該筆，列入審稿表。`us.openai.gpt-6.3-astra` 不接受 `temperature`，請求只指定 `maxTokens`。

A、B 的評估 JSON 含 `hook`（25 個全形字內，ASCII 算半字）、`highlights`（2 至 3 條，各 30 字內）、`caveat`（40 字內或空字串）、`platforms`（Linux、macOS、Windows、瀏覽器可複選，跨平臺或不明須單選）。看點須能在 README 或根目錄找到依據，審閱時請逐條核對。超長會重試一次，仍超長時只保留能完整放入的句子，審稿表列出截句欄位。若沒有完整 hook 或剩不到兩條看點，略過該倉庫。程式用入選的 hook 組合摘要、單行 `picks` 和本期速覽。

長文 `what`、`why`、`limits` 供審稿表與 PR 使用。`evidence`、`candor`、`tryable`、`hype` 各含 `score`（0 至 3 的整數）和 `reason`。`flags` 每項疑慮以 `README「短引文」` 或 `根目錄「名稱」` 起頭，程式核對引文是否存在、根目錄項目是否完整相符。引文能否佐證疑慮仍需人工判讀。

C 清單在 A、B 選稿後處理。官方倉庫使用共用寫作規則與 `prompts/official.txt`，只取 `what` 一至兩句，照常檢查用語，不評分、不排序。連線或內容驗證重試後仍失敗，草稿只列原有的快照連結、星數和授權，審稿表會註明。官方版本由程式依核心倉庫名稱與版本標籤組出 GitHub Releases 連結，並換算臺灣時間。

## 快取與重跑

每筆評估通過結構驗證後立即寫入 `target/digest-work/evals-v2-YYYY-MM-DD/owner__repo--完整SHA.json`，不讀取舊版目錄。快取保留截句前的回覆，重跑時重新核對欄位、分數、引文與長度。官方摘要另存於 `target/digest-work/official-YYYY-MM-DD/`，檔名格式相同。A、B 快取不合格會停止，官方摘要驗證失敗則只列連結，均不自動覆寫。調整模型或提示詞不會使既有快取失效；若要重評，先移走相應檔案。

只允許沿用評估、重新排序時，在 `digest/write/` 執行 `BLOOD_OFFLINE=1 BLOOD_DIGEST_CACHE_ONLY=1 blood run`。缺少快取會立即停止。仍須備妥快照、候選清單與 README 資料。只要有合格倉庫就會連線排序。

一般執行會將排序和理由存到 `target/digest-work/ranking-YYYY-MM-DD.json`。若只想補官方摘要，在倉庫根目錄執行 `BLOOD_DIGEST_OFFICIAL_ONLY=1 ./digest.sh 2027-01-01`。此設定只影響第三階段：沿用 A、B 評估、上次略過的紀錄與排名，只有缺少快取的官方倉庫會呼叫 Bedrock。程式會比對候選清單與 A、B 評估的 SHA-256，再核對兩組排名與合格名單。缺少排序紀錄或核對失敗就停止。快照及 README 仍依各自的快取規則處理。

## 合格、排序與入選

程式計算 `evidence + candor + tryable − hype`。A、B 各自保留 `evidence ≥ 2`、`hype ≤ 1` 且總分至少 7 分的倉庫。C 另列官方動態。一次排序請求包含兩組合格倉庫的名稱、星數、三段文字、四個分項與理由，以及 `flags`（含短引文），不附整份 README 或檔案清單。其他條件相近時，`flags` 提及禁止重用程式碼或授權不明的倉庫往後排。排序提示詞見 `prompts/rank.txt`。

模型需在每組完整列出該組的合格倉庫各一次並給出比較理由。程式驗證名稱、組別、數量、重複與理由格式；跨組重疊的倉庫須在兩組各列一次。排序請求或驗證失敗時重試一次，再失敗就按總分、星數由高至低，再依合併候選時首次出現的順序排列，並在審稿表註明。只在合格名單內選稿，先取 A 至多 4 個，再取 B 至多 1 個。兩組共用擁有者名單（忽略大小寫），遇到重複則依排名往後找。

`terms.json` 每筆用 `term` 指定待查詞，`except` 可列出其他語義的常見詞組。若只想檢查特定語境，可用 `phrases` 列出完整詞組（例如「讀取文件」），避免把一般說明文件列為待修。組稿前檢查每筆評估的所有文字欄位，同一詞只列一次。命中時在審稿表標示「用語待修」，保留原文與入選資格。詞組比對仍可能誤判或漏判，需人工複核。

輸出為 `target/digest-work/draft-YYYY-MM-DD.md` 及 `review-YYYY-MM-DD.md`。程式直接從快照的 `license` 欄位填入專案中繼資訊，缺少、為 `null` 或空白時顯示「未標示」。審稿前應核對模型的功能與授權說法、可疑指令、效能比較、限制和選擇理由。程式會擋下網址和部分效能數字，無法判定所有文字的語意或真偽。

套件權限：`.Fs` 讀寫檔案、`.Env` 取得 `HOME`、`.Stdio` 報告統計和錯誤，以及官方 HTTP 套件要求的 `.Clock`、`.Net`、`.Process`、`.Random`、`.Scheduler`。Blood 0.0.30 的 `.Net` 無法按主機限縮，程式依區域固定使用 Bedrock Runtime HTTPS 主機，不跟隨重新導向。使用 Blood `tls.Unaudited` 與系統信任根，未授予 FFI。
