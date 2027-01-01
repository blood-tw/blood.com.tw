# blood.com.tw

臺灣 Blood 程式語言社群網站（非官方）｜Unofficial Taiwan community for the Blood programming language

網站：<https://blood.com.tw>

## 這是什麼

[Blood](https://blood-lang.org) 是 Anomaly（OpenCode 團隊）在 2026 年 12 月 22 日發表的開源程式語言。這裡是臺灣的中文社群據點，做三件事：

- 技術交流：在[討論區](https://github.com/blood-tw/blood.com.tw/discussions)問問題、分享作品。
- 中文內容：文件翻譯、教學、術語對照表。
- 一起寫東西：這個網站本身就是社群的共同專案，之後會改用 Blood 寫。

本社群成立於 2027 年 1 月 1 日。

## 非官方聲明

本社群與 Anomaly 及 Blood 官方團隊無隸屬關係。語言的官方資訊請以 [blood-lang.org](https://blood-lang.org) 和 [anomalyco/blood](https://github.com/anomalyco/blood) 為準。

GitHub 上另有同名的 jkindrix/blood，是不同作者的另一個語言，跟本社群無關。

## 目前狀態

剛成立。首頁是一頁靜態 HTML，Blood 版的網站還沒開始寫。

Blood 目前是 pre-alpha，1.0 之前不保證向後相容。這裡的教學和範例都會標明對應的 Blood 版本號。

## 目錄

```
public/         目前的首頁（靜態檔）
wrangler.jsonc  Cloudflare 部署設定
content/     中文內容（Markdown），與網站程式分開存放
site/        用 Blood 寫的網站程式
```

`content/` 和 `site/` 會在有內容時建立。內容與程式分開，是因為 Blood 的 Web 框架還在快速變動，框架改版時內容不受影響。

## 怎麼參與

- 有問題或想法：到[討論區](https://github.com/blood-tw/blood.com.tw/discussions)開一串。
- 發現錯字或錯誤：直接發 PR。
- 想翻譯或寫教學：先在討論區說一聲，避免跟別人重工。
- 想幫忙寫網站：看 Issues 裡有沒有想做的項目，或自己開一個。

請不要用 AI 大量產生未經檢查的內容發上來。用 AI 輔助沒問題，但送出前請自己讀過、跑過。

## 授權

- 程式碼：[MIT](LICENSE)
- `content/` 內的文字內容：[CC BY-SA 4.0](https://creativecommons.org/licenses/by-sa/4.0/deed.zh-hant)
