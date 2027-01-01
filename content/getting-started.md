---
title: 開始使用 Blood
nav: 開始使用
description: 在 Linux 或 macOS 安裝 Blood，建立並執行第一個專案。
order: 10
topnav: true
---

**Blood 0.0.30** · 這份教學從全新安裝開始。指令已在 Linux x86-64 實跑；macOS 使用同一套官方安裝程式，尚未在實機驗證。

## 確認環境

- **Linux x86-64**：支援 x86-64-v3 的處理器、glibc 2.27 以上、Clang 16 以上。
- **Linux ARM64**：AWS Graviton2 或 Raspberry Pi 5 等級以上的處理器、glibc 2.27 以上、Clang 18 以上。
- **macOS**：Apple Silicon、macOS 15 以上，安裝 Xcode 命令列工具，使用 Apple Clang 17 以上或上游 Clang 18 以上。

## 安裝指定版本

在終端機切換到一個空目錄，下載官方安裝程式。先讀過 `install.sh`，確認內容後再執行下一段指令。

```sh
curl -fsSL https://raw.githubusercontent.com/anomalyco/blood/v0.0.30/tools/install/install.sh -o install.sh
```

```sh
sh install.sh --version 0.0.30
export PATH="$HOME/.blood/bin:$PATH"
blood --version
```

看到 `blood 0.0.30` 就可以繼續。安裝程式會把這個版本設為預設值。上面的 `export` 只影響目前的終端機；若要讓新視窗也找得到 Blood，將同一行加到你使用的 shell 啟動檔。

## 建立第一個專案

```sh
blood new hello
cd hello
blood test
blood run
```

`blood new` 會建立 `hello` 目錄。測試通過後，最後一行指令會印出 `hello from hello`。

打開 `main.blood`，可以看到這段函式（Blood 0.0.30）：

```blood
pub fn greet() -> str {
    "hello from hello\n"
}
```

`greet` 回傳一個字串。檔案裡的 `main` 把它寫到終端機，`test` 則檢查字串和預期的內容是否一致。找找看，最後的換行字元在測試裡怎麼寫？

## 來源

這是社群翻譯與實作筆記，以[官方快速開始](https://github.com/anomalyco/blood/blob/v0.0.30/README.md#get-started)和 [0.0.30 發行說明](https://github.com/anomalyco/blood/releases/tag/v0.0.30)原文為準。ARM64 的 Clang 需求依這一版的發行說明更新。安裝程式與專案範本出自 Anomaly 的 Blood，採用 [MIT 授權](https://github.com/anomalyco/blood/blob/v0.0.30/LICENSE)。
