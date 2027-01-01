# Blood 臺灣社群｜臺灣第一個 Blood 社群

[網站](https://blood.com.tw) · [討論區](https://github.com/blood-tw/blood.com.tw/discussions) · [貢獻指南](CONTRIBUTING.md)

Blood 在 2026 年 12 月 22 日公開。十天後，2027 年 1 月 1 日，Blood 臺灣社群成立。我們在這裡整理中文教學、核對術語，分享用 Blood 寫的作品。

本社群由臺灣開發者獨立經營，與 Anomaly 沒有隸屬關係。Blood 語言的官方資訊以 [blood-lang.org](https://blood-lang.org) 為準。

## 這個站本身就是 Blood 寫的

`site/` 的 Blood 程式用 `web.docs` 解析 Markdown 和上色，用 `web.build.Site` 產生靜態網站。首頁、開始使用、術語對照表、參與、關於及 404 都是 Tier 0，瀏覽器下載的 JS 和 WASM 各為 0 B。只有 `/lab/` 字串實驗室會載入 blood-web 的 JS 和 Blood 編譯的 WebAssembly。

| 項目 | 鎖定版本 |
| --- | --- |
| [Blood](https://github.com/anomalyco/blood/releases/tag/v0.0.30) | `0.0.30` |
| [blood-web v4](https://github.com/anomalyco/blood-web/tree/0f495e5a35b9015223232343c56635df6e172f2e) | `0f495e5a35b9015223232343c56635df6e172f2e` |

Blood 尚在 pre-alpha，1.0 前不保證相容。blood-web 是實驗性框架，可能整個改寫或移除。文章獨立存放，換框架時也能保留。

## 本機建置與預覽

只想看目前的網站，可以直接預覽已提交的 `dist/`。在儲存庫根目錄執行：

```sh
python3 -m http.server 8000 --bind 127.0.0.1 --directory dist
```

開啟 <http://127.0.0.1:8000/>。按 Ctrl+C 停止。Python 伺服器可直接看 `/404.html`，未知路徑會顯示 Python 自己的錯誤頁，也不會解析 `_headers`。

要重建，請先依照[開始使用](content/getting-started.md)安裝 Blood 和相符的 Clang。已安裝其他版本的使用者可以執行 `blood toolchain install 0.0.30` 並保留原本的預設版本。建置指令只有一個：

```sh
./build
```

腳本進入 `site/` 執行 `blood run`，由 `package.blood` 選擇工具鏈。第一次建置需要 Git 和網路下載鎖定的相依套件。一般建置讀取已提交的 `site/compiled/lab.wasm`，不需要 `wasm-ld`、Node.js 或另外安裝 `blood-web` CLI。修改互動程式時才需[重新編譯實驗室](CONTRIBUTING.md#修改字串實驗室)。

## 目錄

| 路徑 | 用途 |
| --- | --- |
| `content/*.md` | 繁體中文頁面，檔頭控制標題、摘要與導覽 |
| `site/package.blood`、`site/package.lock` | 工具鏈版本、Git 相依與內容雜湊 |
| `site/main.blood`、`site/content.blood` | 建置入口、掃描 Markdown、排序與檢查 |
| `site/layout.blood`、`site/render.blood` | 全站版面、中文錨點與靜態程式碼區塊 |
| `site/styles.css`、`site/public/` | 共用樣式、原樣複製的靜態資產 |
| `site/lab.blood`、`site/compiled/` | 實驗室原始碼與預先編譯的 WASM |
| `site/site_tests.blood` | 網站測試；互動測試與程式同在 `lab.blood` |
| `target/` | 本機建置報告，Git 忽略 |
| `dist/` | 可直接發布的網站，與原始碼一起提交 |
| `wrangler.jsonc` | Cloudflare Workers 靜態資產設定 |

## 發布

Cloudflare 沒有 Blood 編譯器。每次修改都請重建並提交 `dist/`，在分支或 PR 的 Preview 檢查。合併到 `main` 會自動執行 `npx wrangler deploy`，發布到 `blood-com-tw`。

Workers 會[解析 `dist/_headers`](https://developers.cloudflare.com/workers/static-assets/headers/)，把規則套用到靜態資產回應，包含帶雜湊檔名的 `/assets/*` 長期快取。這些規則不套用到 Worker 程式自行產生的回應。`assets.not_found_handling` 設為 [`404-page`](https://developers.cloudflare.com/workers/static-assets/routing/static-site-generation/)，讓不存在的路徑以 HTTP 404 回傳 `dist/404.html`。

## 授權

- 本站程式碼：[MIT](LICENSE)。
- `content/` 原創文字：[CC BY-SA 4.0](https://creativecommons.org/licenses/by-sa/4.0/deed.zh-hant)。
- Blood、blood-web、官方範例與文件原文：[Anomaly 的 MIT 授權](site/public/THIRD-PARTY-NOTICES.txt)。
