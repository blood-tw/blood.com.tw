#!/bin/sh
set +x
set -eu
umask 077

die() { printf '%s\n' "$*" >&2; exit 1; }

secret=$HOME/.config/blood-digest/env
[ -f "$secret" ] && [ -r "$secret" ] || die '無法讀取機密檔，請檢查掛載與 UID。'
[ "$(stat -c %a "$secret")" = 600 ] || die '機密檔權限須為 600。'
# 檔案只當資料讀取，不交給 shell 執行。Bedrock 自行讀取同一個唯讀檔。
unset GH_TOKEN GH_DEBUG GIT_TRACE GIT_TRACE_CURL GIT_CURL_VERBOSE
bedrock=no
while IFS= read -r line || [ -n "$line" ]; do
    case $line in
        GH_TOKEN=?*) GH_TOKEN=${line#GH_TOKEN=} ;;
        AWS_BEARER_TOKEN_BEDROCK=?*) bedrock=yes ;;
    esac
done < "$secret"
unset line
[ -n "${GH_TOKEN:-}" ] && [ "$bedrock" = yes ] || die '機密檔缺少 GH_TOKEN 或 AWS_BEARER_TOKEN_BEDROCK。'

ref=${DIGEST_CODE_REF:-daily-digest}
git check-ref-format "refs/heads/$ref" || die 'DIGEST_CODE_REF 分支名稱無效。'
case $ref in -*) die 'DIGEST_CODE_REF 不能以 - 開頭。' ;; esac
repo=https://github.com/blood-tw/blood.com.tw.git
remote_git() {
    GH_TOKEN=$GH_TOKEN git -c credential.helper= -c 'credential.https://github.com.helper=!gh auth git-credential' "$@"
}

cd /work
exec 8>run.lock
flock -n 8 || die '已有日報容器在執行。'
if [ ! -d code/.git ]; then
    remote_git clone --no-checkout "$repo" code
else
    [ "$(git -C code remote get-url origin)" = "$repo" ] || die '工作目錄的 origin 不符。'
    remote_git -C code fetch --prune origin
fi
cd code
git checkout -B "$ref" "refs/remotes/origin/$ref"

# 空資料卷缺少 Blood 的下載紀錄，--frozen 會拒絕第一次抓取。
# 先按鎖檔取得套件，再確認版本未變，供 digest.sh 離線執行。
for pkg in digest/snapshot digest/readmes digest/write; do
    (cd "$pkg" && blood pkg fetch)
    git diff --quiet HEAD -- "$pkg/package.lock" || die "$pkg/package.lock 有變動，停止執行。"
done
export GH_TOKEN
exec ./digest/deploy/publish.sh "$@"
