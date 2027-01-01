---
title: Blood 字串實驗室
nav: 字串實驗室
description: 用 Blood 拆解中文字和表情符號的 UTF-8 編碼。
order: 50
---

**Blood 0.0.30** · 把輸入框裡的「臺灣」換成「🌱」，看看位元組和碼位各少了多少。每一格上方是 UTF-8 位元組的十六進位表示，下方是對應的文字，`␣` 代表空格。

## 為什麼是 12 和 8？

`Blood` 的五個英文字母和一個空格各占一個位元組。「臺」和「灣」在 UTF-8 裡各占三個位元組。加起來是 12 個位元組、8 個 Unicode 碼位。

再試試 `🇹🇼`。畫面上看起來是一面旗子，實際上由兩個碼位組成。碼位數和肉眼看到的字數不一定相同。

## 瀏覽器正在執行的 Blood 程式

這段程式用 `len()` 取得位元組數，用 `std.text.char_count` 計算 Unicode 純量值的個數。實驗室透過 blood-web 載入 Blood 編譯的 WebAssembly，輸入的文字留在你的瀏覽器裡。

```blood sample=lab.blood#inspect
```
