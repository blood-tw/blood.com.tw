# 每天產生日報 PR

這是一個執行一次就結束的工作。每天由伺服器的 cron 啟動容器，產生臺灣時間昨天的日報。有人審閱並合併 PR 後，文章才會上線。程式只會推送 `digest/YYYY-MM-DD`，不會推送 `main` 或合併 PR。

## 先準備

- 一臺裝好 Docker Engine 和 Docker Compose 的 Linux 伺服器。以下範例使用一般的 Docker，不啟用使用者命名空間重新映射。處理器須支援 Blood 0.0.30（Linux x86-64-v3 或 ARM64）。容器上限為 4 GiB 記憶體、256 個行程與執行緒，請預留建置空間。
- 在伺服器上把 `daily-digest` 分支的 `digest/deploy/` 放到 `/opt/blood-digest/`，讓該目錄內直接包含 `compose.yaml`、`Dockerfile`、`.dockerignore` 和 `entrypoint.sh`。下列指令都在這個目錄執行。日報程式會在容器內另行下載。
- 可呼叫 `digest/write/config.json` 指定模型和區域的 Bedrock 金鑰。實際產生草稿會計費。
- GitHub 權杖 `GH_TOKEN`。可用只授權給 `blood-tw/blood.com.tw` 的 fine-grained token，給 Contents 和 Pull requests 讀寫權限。請在 GitHub 保護 `main`，要求經過 PR 審閱，勿給機器人繞過保護的權限。
- 允許連線到 GitHub、Blood Watch 和 Bedrock。只讓受信任的人修改日報程式分支及 `main` 的建置腳本，兩者都會在能讀取機密的容器裡執行。

## 機密檔

機密檔放在倉庫與映像檔建置目錄以外。第一次建立時執行：

```sh
sudo install -d -m 711 /etc/blood-digest
sudo touch /etc/blood-digest/env
sudo chmod 600 /etc/blood-digest/env
sudoedit /etc/blood-digest/env
sudo chown 10001:10001 /etc/blood-digest/env
```

只填以下兩行，等號後直接寫值，不加引號、空白或 `export`。不要把金鑰貼在命令列或 Compose 設定中。

```text
AWS_BEARER_TOKEN_BEDROCK=填入Bedrock金鑰
GH_TOKEN=填入GitHub權杖
```

檔案維持 `600`。容器以 UID/GID `10001:10001` 執行；若使用 rootless Docker 或 UID 映射，請改用對應的主機 UID。可以用 `DIGEST_SECRET_FILE` 指定其他絕對路徑。Compose 將此檔案唯讀掛載到容器的 `~/.config/blood-digest/env`，Bedrock 直接讀取，啟動腳本另取出 `GH_TOKEN` 供 Git 和 `gh` 使用。在 SELinux 主機上，`Z` 會為檔案加上容器專用標籤，請使用日報專用的機密檔。請不要開啟 shell 追蹤或 Git、`gh` 的除錯紀錄。

## 建置和試跑

```sh
cd /opt/blood-digest
docker compose build
DIGEST_DRY_RUN=1 docker compose run --rm digest
```

指定日期時，在 `digest` 後加上日期，例如：

```sh
DIGEST_DRY_RUN=1 docker compose run --rm digest 2027-01-01
```

容器會在具名資料卷的 `/work/code` 複製或更新倉庫，預設使用 `daily-digest`，可透過 `DIGEST_CODE_REF` 指定其他受信任的分支。啟動時先按鎖檔下載 Blood 套件，供 `./digest.sh` 離線載入。工作目錄、`target/` 和套件快取都會保留；請勿任意刪除資料卷。每次執行都會更新程式分支，調整 Dockerfile 或啟動腳本時才需要更新伺服器上的部署檔案並重建映像檔。

`publish.sh` 先查詢同日分支與 PR，已有任一項就結束，省下模型請求。通過檢查後，試跑也會實際取得資料、呼叫模型和建置網站，最後印出將提交的檔案及 PR 內文，不會 commit、push 或變更 PR。草稿結尾會加上審閱與討論區說明。沒有入選專案就停刊。網站從 `origin/main` 在暫存目錄建置，檢查只有當日文章和 `dist/` 有變更。暫存目錄在結束時清除。

重做開啟中的日報可用 `DIGEST_REPLACE=1 docker compose run --rm digest 2027-01-01`。程式照常使用相符的快取，重新選稿、建置，以 `--force-with-lease` 取代同一 `digest/日期` 分支並更新原 PR 內文。重做會覆蓋該分支先前的人工修改；若產稿期間 PR 狀態或分支版本變動則停止。只有分支、已關閉或已合併時略過。完全沒有分支與 PR 時照常建立。

確認試跑結果後，正式執行用 `docker compose run --rm digest`。若只要測發佈邏輯，可以在程式碼倉庫執行 `sh digest/deploy/test-publish.sh`，只用本機假遠端、假 `gh`、假日報與假建置，不需要權杖。

## 每天自動執行

以有權執行 Docker 的帳號執行 `crontab -e`。若伺服器使用 **UTC**，臺灣每天早上 **08:37** 是同一天 **00:37 UTC**，加入以下一行（請先確認 Docker 的路徑）：

```cron
37 0 * * * umask 077; cd /opt/blood-digest && /usr/bin/docker compose run --rm -T digest >> "$HOME/blood-digest.log" 2>&1
```

若伺服器使用臺灣時區，把開頭的 `37 0` 換成 `37 8`。只設定一份排程。日期由腳本以 UTC+8 計算，和主機時區無關。

## 出錯時

手動執行直接看終端機。排程執行用 `tail -n 100 "$HOME/blood-digest.log"` 看最近的步驟、錯誤與 PR 網址；`--rm` 會移除執行完的容器。若完全沒有紀錄，請檢查 cron 服務、Docker 權限和路徑。請限制紀錄檔權限並定期輪替。

- 快照過舊：未滿 20 小時仍會沿用上次下載的快照，請等保護期過後再指定原日期執行。
- 變更超出範圍：先查明 `main` 的建置為何產生其他變更，不要放寬範圍或手動推送到 `main`。
- 已推送分支但開 PR 失敗：先到 GitHub 確認是否已有 PR。若沒有，請維護者從該 `digest/日期` 分支手動開到 `main`；重跑會因分支存在而略過。

## 升級 Blood

1. 依 `content/getting-started.md` 的方式，從新版本標籤下載 `tools/install/install.sh`，先讀過程式，再用 `sha256sum install.sh` 計算雜湊。更新 `Dockerfile` 的 `BLOOD_VERSION` 和 `sha256sum -c` 前的雜湊值。
2. 核對 `digest/`、`digest/snapshot/`、`digest/readmes/`、`digest/write/` 的 `package.blood` 中的 `toolchain`，按新版本更新相依套件的 `package.lock`，逐一執行 `blood test`。另確認 `main` 上 `site/package.blood` 和鎖檔相容；網站升級請另開 PR。
3. 更新伺服器上的部署檔案，重新建置並試跑，確認日報與 `main` 網站都能順利建置。
