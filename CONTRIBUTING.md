# 參與 Blood 臺灣社群網站

提問、分享作品或認領翻譯請到[討論區](https://github.com/blood-tw/blood.com.tw/discussions)。錯字可以直接送 PR。使用 AI 協助時，請親自核對內容、來源與範例。

## 新增一頁，只要兩步

先照 [README](README.md) 準備 Blood 0.0.30。接下來不用改 Blood 程式。

1. 新增一個 UTF-8 檔案，例如 `content/faq.md`，複製以下內容再改寫。
2. 在儲存庫根目錄執行 `./build`。在[本機預覽](README.md#本機建置與預覽)確認 `/faq/`、首頁索引與連結，把 Markdown 和 `dist/` 的所有變更一起提交到你的分支，送出 PR。

```md
---
title: 常見問題
description: 整理安裝 Blood 時常遇到的問題。
---

## 如何開始？

先讀[開始使用](/getting-started/)，確認作業系統與編譯器版本。
```

檔名用小寫英文字母、數字與中間的連字號。僅掃描 `content/` 第一層。`index.md` 產生首頁，`404.md` 產生 `404.html`，`lab.md` 掛載實驗室，`assets` 保留給靜態檔案。網址從 `/` 開始，一般頁面以 `/` 結尾。

### 檔頭與導覽

檔頭放在檔案最前面，兩行 `---` 之間每行寫一個 `欄位: 值`，不加引號。可用欄位如下：

| 欄位 | 範例 | 規則 |
| --- | --- | --- |
| `title` | `開始使用 Blood` | 必填。自動產生主標題與網頁標題，正文從 `##` 開始 |
| `description` | `安裝 Blood 並執行範例。` | 必填。首頁索引與搜尋摘要共用 |
| `nav` | `開始使用` | 短標題，省略時採用 `title` |
| `order` | `10` | 非負整數，小的排前面，同序號按檔名排序；未指定排在最後 |
| `topnav` | `true` | 預設 `false`，只有明列 `true` 才加入頂部導覽 |
| `picks` | `demo :: 行事曆工具` | 日報選填。每項寫「倉庫名稱 :: 一句話介紹」，多項以 ` \|\| ` 分隔，放在同一行 |

首頁索引自動列出一般頁面，排除首頁、404 與各期日報。頂部空間有限，新文章原則上留在首頁索引。刪除或改名時也要檢查文章中的連結。

`content/digest.md` 是日報列表頁。各期檔名使用 `digest-YYYY-MM-DD.md`，例如 `digest-2027-01-01.md`。建置時會檢查日期，依日期由新到舊列入 `/digest/`，首頁顯示最新一期與前四期連結。日期無效的檔名仍按一般文章處理。

### Markdown 與錨點

可使用段落、小標、粗斜體、行內程式碼、清單、連結、表格、引文及圍欄程式碼區塊。標示 `blood` 或 `sh` 可在建置時上色。`web.docs` 支援 Markdown 的一部分；請避免直接嵌入 HTML、一般圖片、程式碼分頁或依賴外掛的語法。

標題錨點保留 Unicode 字母和數字，字母轉小寫，連續空白和標點合成一個 `-`，去掉首尾分隔符。`## 安裝方式` 對應 `#安裝方式`，`## 在 Linux 安裝 Blood` 對應 `#在-linux-安裝-blood`。重複時從 `-2` 開始尋找可用名稱；全是標點時使用 `section`。`main` 保留給跳到主要內容的連結。

### 教學與翻譯

- 使用繁體中文與臺灣用語。標明 Blood 版本，逐一實跑指令與程式碼，分清實測平台與官方列出的支援平台。
- 翻譯請附原文固定版本連結、作者與授權，寫明「社群翻譯，以原文為準」。Blood 官方文件是 MIT 授權，保留[原授權文字](site/public/THIRD-PARTY-NOTICES.txt)。
- 術語表逐條附官方繁體中文 README 或官方文件的依據。沒有出處的譯名先在討論區討論。

## 修改樣式與版面

改 `site/styles.css`，最上面的色彩變數分淺色與深色。全站導覽和頁尾在 `site/layout.blood`；Markdown 區塊、標題錨點和程式碼上色在 `site/render.blood`。使用系統字型，不加入官方標誌。改完執行 `./build`，檢查約 380px 寬的手機與桌面、深淺色和鍵盤焦點。長程式碼可在區塊內左右捲動。

## 修改字串實驗室

只改文章或樣式可跳過這節。變更 `site/lab.blood`、Blood 或 blood-web 時，需要支援 wasm32 的 Clang 和 `wasm-ld`。在根目錄執行：

```sh
./build-lab
./build
```

第一步編譯 `site.lab.bw_call` 到 `site/compiled/lab.wasm`。第二步使用這份檔案組裝網站，並把 `lab.blood` 的 `docs:start inspect` 與 `docs:end inspect` 之間的原始碼放進文章。請保留標記，在瀏覽器輸入「臺🌱」，確認顯示 7 位元組、2 個碼位。提交原始碼、`site/compiled/lab.wasm` 與 `dist/`。

## 測試與重建

以下指令由根目錄開始：

```sh
cd site
blood check --all-errors
blood lint
blood test
cd ..
./build
git status --short
```

純內容頁的建置報告應為 `tier=0`，JS 和 WASM 都是 0 B。`/lab/` 是 Tier 2。確認新資產與過期資產的刪除都已提交。建置會替換整個 `dist/`，請勿在裡面手動修檔。提交後可移除 `dist/` 和 `target/` 再執行 `./build`，`git status --short` 應無輸出。

## 升級 Blood 與 blood-web

1. 從 [blood-web 的 dev 分支](https://github.com/anomalyco/blood-web/tree/dev) 選定完整提交 SHA，先讀該次的 `workspace.blood`、`README.md`、`AGENTS.md`、`examples/docs/` 和 `examples/landing/`。記下它指定的 Blood 版本。
2. 用 `blood toolchain install X.Y.Z` 並存安裝該版本。閱讀工具鏈 `share/migrations/UPGRADE.md` 和 `api-diff.txt`，將 `site/package.blood` 的 `toolchain` 更新到同一版，所有 blood-web 的 `rev` 同時換成同一個完整 SHA。
3. 進入 `site/`，確認 `blood --version`，執行 `blood pkg lock`。若工具鏈也變更，依官方升級指南執行 `blood pkg update` 更新第一方相依。檢查 `package.lock` 的版本、來源、雜湊與權限變化。需要語法遷移時，先用 `blood rewrite --from 舊版 --to 新版` 預覽。
4. 重跑檢查與測試，從根目錄依序跑 `./build-lab` 和 `./build`。檢查導覽、錨點、教學、實驗室互動與各頁下載大小。同步更新 README、關於頁和已重新驗證的教學版本。

升級後若出錯，先看第一個編譯錯誤。相依解析先查 `site/package.blood` 和 `package.lock`；建置與路徑查上游 `pkg/web/build/`；Markdown 查 `pkg/web/docs/{page,parse,render}.blood`；互動查 `pkg/web/app.blood`、`host.blood` 和對應版本的 `web.runtime`。保留測試與 lint 規則，修正問題或退回成對的舊版本。
