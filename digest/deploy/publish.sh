#!/bin/sh
set +x
set -eu
umask 077

die() { printf '%s\n' "$*" >&2; exit 1; }

# 不把權杖傳給日報程式、網站建置或寫入 Git 設定。
unset token
token=${GH_TOKEN:?需要設定 GH_TOKEN}
unset GH_TOKEN GH_DEBUG GIT_TRACE GIT_TRACE_CURL GIT_CURL_VERBOSE GIT_TRACE_PACKET
export GIT_TERMINAL_PROMPT=0 GH_PROMPT_DISABLED=1 GH_NO_UPDATE_NOTIFIER=1
remote_git() {
    GH_TOKEN=$token git -c credential.helper= -c 'credential.https://github.com.helper=!gh auth git-credential' "$@"
}

[ "$#" -le 1 ] || die '用法：publish.sh [YYYY-MM-DD]'
day=${1-$(TZ=UTC-8 date -d yesterday +%F)}
case $day in
    [0-9][0-9][0-9][0-9]-[0-9][0-9]-[0-9][0-9]) ;;
    *) die '日期格式必須是 YYYY-MM-DD。' ;;
esac
[ "$(date -u -d "$day" +%F)" = "$day" ] || die '日期無效。'
case ${DIGEST_DRY_RUN:-0} in 0|1) ;; *) die 'DIGEST_DRY_RUN 只接受 0 或 1。' ;; esac
case ${DIGEST_REPLACE:-0} in 0|1) ;; *) die 'DIGEST_REPLACE 只接受 0 或 1。' ;; esac

cd "$(dirname "$0")/../.."
code=$(pwd -P)
ref=${DIGEST_CODE_REF:-daily-digest}
[ "$(git branch --show-current)" = "$ref" ] || die "請在程式碼分支 $ref 執行。"
repo=blood-tw/blood.com.tw
branch=digest/$day
article=content/digest-$day.md
draft=$code/target/digest-work/draft-$day.md
review=$code/target/digest-work/review-$day.md
title="專案精選日報 $day"

mkdir -p target
exec 9>target/publish.lock
flock -n 9 || die '另一份日報正在發佈。'
tmp=$(mktemp -d "${TMPDIR:-/tmp}/blood-publish.XXXXXXXX")
trap 'rm -rf "$tmp"' 0
trap 'exit 1' HUP INT TERM

# 在任何模型請求之前記下遠端版本；重做期間不能放寬這個 lease。
remote=$(remote_git ls-remote --heads origin "refs/heads/$branch") || die '查詢遠端分支失敗。'
if [ -n "$remote" ] && [ "${DIGEST_REPLACE:-0}" != 1 ]; then
    echo "遠端已有 $branch，略過發佈。"
    exit 0
fi
lookup_pr() {
    GH_TOKEN=$token gh pr list --repo "$repo" --state all --head "$branch" \
        --json number,state,isCrossRepository,baseRefName,headRefName,headRefOid \
        --jq 'map(select(.isCrossRepository == false)) | (map(select(.state == "OPEN"))[0] // .[0]) | select(. != null) | [.number,.state,.baseRefName,.headRefName,.headRefOid] | @tsv'
}
pr=$(lookup_pr) || die '查詢 PR 失敗。'
expected=''
if [ -n "$pr" ]; then
    read -r number state base_ref head_ref head_oid <<EOF
$pr
EOF
    case $state in
        CLOSED) echo "$branch 已有 PR #$number（已關閉），略過發佈。"; exit 0 ;;
        MERGED) echo "$branch 已有 PR #$number（已合併），略過發佈。"; exit 0 ;;
        OPEN) ;;
        *) die 'PR 狀態不明。' ;;
    esac
    if [ "${DIGEST_REPLACE:-0}" != 1 ]; then
        echo "$branch 已有 PR #$number，略過發佈。"
        exit 0
    fi
    [ "$base_ref" = main ] && [ "$head_ref" = "$branch" ] || die 'PR 分支不符，拒絕重做。'
    expected=$(printf '%s\n' "$remote" | cut -f1)
    [ -n "$expected" ] && [ "$expected" = "$head_oid" ] || die '遠端分支不存在或與 PR 版本不符。'
elif [ -n "$remote" ]; then
    echo "遠端已有 $branch，沒有開啟中的 PR，略過發佈。"
    exit 0
fi

# 保留成功輸出的請求統計；失敗原因由 digest.sh 寫到標準錯誤。
./digest.sh "$day" > "$tmp/summary" || die "產生 $day 日報失敗。"
cat "$tmp/summary"
[ -s "$draft" ] || die '找不到日報草稿。'
footer='本期由程式從 Blood Watch 資料初選、AI 撰寫介紹，經維護者審閱後刊出。發現錯誤或想推薦專案，歡迎到[討論區](https://github.com/blood-tw/blood.com.tw/discussions)提出。'
if [ "$(tail -n 1 "$draft")" != "$footer" ]; then
    printf '\n%s\n' "$footer" >> "$draft"
fi
awk '/^## 官方動態$/ {exit} /^[^ ]+\/[^ ]+ · ★ [0-9]+ · / {print "- `" $1 "`"}' "$draft" > "$tmp/picks"
if [ ! -s "$tmp/picks" ]; then
    echo '本日停刊'
    exit 0
fi

# 獨立 clone，發佈分支、索引和建置結果都只存在於暫存目錄。
origin=$(git remote get-url origin)
remote_git clone --quiet --single-branch --branch main "$origin" "$tmp/release"
cd "$tmp/release"
git switch --quiet --no-track -c "$branch" origin/main
base=$(git rev-parse HEAD)
[ ! -L content ] && [ ! -e "$article" ] && [ ! -L "$article" ] || die "無法安全新增 $article。"
cp "$draft" "$article"
./build || die '網站建置失敗。'

# 同時檢查已暫存、未暫存及新檔，停用重新命名偵測以核對來源與目的路徑。
# ./build 在 Git 忽略的 target/ 留下建置快取。
[ "$(git rev-parse HEAD)" = "$base" ] && [ "$(git branch --show-current)" = "$branch" ] || die '建置時分支或提交已變動。'
outside=$(git status --porcelain=v1 --no-renames --untracked-files=all -- . \
    ":(exclude,literal)$article" ':(exclude)dist/')
if [ -n "$outside" ]; then
    printf '變更超出允許範圍：\n%s\n' "$outside" >&2
    exit 1
fi
[ -f "$article" ] && [ ! -L "$article" ] && cmp -s "$draft" "$article" || die '建置後文章與草稿不符。'
git add -A -- "$article" dist/
git diff --cached --name-only --no-renames > "$tmp/files"
grep -Fxq "$article" "$tmp/files" || die '文章未納入變更。'

{
    printf '## 入選專案\n\n'
    cat "$tmp/picks"
    printf '\n'
    awk '/^## 排序名次與理由$/ {printing=1; found=1}
         /^## 分項理由與疑慮$/ {printing=0}
         printing {print}
         END {if (!found) exit 1}' "$review" || die '缺少審稿表排序名次與理由。'
    printf '\n## 評估失敗或用語待修\n\n'
    awk -F ' *[|] *' '/^## / {exit}
         /^\| / && /評估失敗|用語待修/ {
             printf "- %s：", $3
             if ($10 ~ /評估失敗/) printf "%s", $10
             if ($11 ~ /評估失敗/) printf "%s", $11
             if ($12 ~ /用語待修/) printf "%s", $12
             print ""; found=1
         }
         END {if (!found) print "無"}' "$review"
    printf '\n## 各階段請求統計\n\n'
    awk '/：請求 [0-9]+ 次，失敗 [0-9]+ 次/ {print "- " $0; n++}
         END {if (n != 6) exit 1}' "$tmp/summary" || die '缺少階段請求統計。'
    printf '\n請維護者審閱後再合併，合併即上線\n'
} > "$tmp/body"

if [ "${DIGEST_DRY_RUN:-0}" = 1 ]; then
    echo '試跑：將要 commit 的檔案'
    cat "$tmp/files"
    echo 'PR 內文：'
    cat "$tmp/body"
    exit 0
fi

unset GIT_AUTHOR_NAME GIT_AUTHOR_EMAIL GIT_COMMITTER_NAME GIT_COMMITTER_EMAIL
git -c user.name='blood-tw digest bot' -c user.email='blood-tw-digest@users.noreply.github.com' \
    commit -m "$title"
case $branch in digest/"$day") ;; *) die '拒絕推送非日報分支。' ;; esac
if [ -n "$expected" ]; then
    current=$(lookup_pr) || die '重新查詢 PR 失敗。'
    [ "$current" = "$pr" ] || die 'PR 狀態或版本已改變，取消重做。'
fi
remote_git -c push.followTags=false push --force-with-lease="refs/heads/$branch:$expected" origin "HEAD:refs/heads/$branch"
if [ -n "$expected" ]; then
    GH_TOKEN=$token gh pr edit "$number" --repo "$repo" --body-file "$tmp/body"
    exit 0
fi
GH_TOKEN=$token gh pr create --repo "$repo" --base main --head "$branch" --title "$title" --body-file "$tmp/body"
