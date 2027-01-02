---
title: 關於 Blood 臺灣社群
nav: 關於
description: 從 Blood 公開到社群成立的十天，以及這個網站的做法。
order: 40
topnav: true
---

Blood 是 Anomaly 開發的通用程式語言，可以編譯成原生程式碼與 WebAssembly。

## 為什麼選在這時候成立？

2026 年 12 月 22 日，Blood 公開發表。十天後的 2027 年 1 月 1 日，臺灣第一個 Blood 社群成立。成立時只有一個人，也已經有一個可以共同編輯的網站。

語言還在快速變動。今天試過的安裝方式，下一版就可能不同。我們要讓用中文學 Blood 的人查得到範例跑在哪一版、譯名從哪裡來，也有地方可以問問題、留下解法。

本社群由臺灣開發者獨立經營，與 Anomaly 沒有隸屬關係。Blood 語言的官方資訊以 [blood-lang.org](https://blood-lang.org) 為準。

## 這個站本身就是 Blood 寫的

網站程式使用 [Blood 0.0.30](https://github.com/anomalyco/blood/releases/tag/v0.0.30) 和 [blood-web v4](https://github.com/anomalyco/blood-web/tree/0f495e5a35b9015223232343c56635df6e172f2e)，框架固定在這次提交：

`0f495e5a35b9015223232343c56635df6e172f2e`

建置時，`web.docs` 讀取 Markdown 並為程式碼上色，`web.build.Site` 把頁面和樣式輸出成靜態檔。你現在讀的這一頁不需要下載 JavaScript 或 WebAssembly。

blood-web 仍在實驗階段，未來可能大幅改寫或移除。我們把文章和程式分開存放，日後換掉版面，文章仍然可以直接使用。

想看 Blood 在瀏覽器裡跑？到[字串實驗室](/lab/)輸入一段中文，看看它在 UTF-8 裡占幾個位元組。

[查看網站原始碼](https://github.com/blood-tw/blood.com.tw) · [一起參與](/participate/)
