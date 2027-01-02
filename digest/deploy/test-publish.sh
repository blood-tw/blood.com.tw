#!/bin/sh
# 全程只用暫存目錄內的 Git 倉庫、假日報、假建置和假 gh。
set -eu
umask 077
src=$(cd "$(dirname "$0")" && pwd -P)
fixture=$(mktemp -d "${TMPDIR:-/tmp}/blood-publish-test.XXXXXXXX")
trap 'rm -rf "$fixture"' 0
trap 'exit 1' HUP INT TERM
export fixture HOME=$fixture/home GIT_CONFIG_NOSYSTEM=1 GIT_ALLOW_PROTOCOL=file
export GH_TOKEN=fake-token-for-local-test PATH=$fixture/bin:$PATH
unset GIT_DIR GIT_WORK_TREE GIT_INDEX_FILE DIGEST_DRY_RUN DIGEST_CODE_REF DIGEST_REPLACE
mkdir -p "$HOME" "$fixture/bin"
cd "$fixture"
git init -q -b main code
cd code
git config user.name 'test'
git config user.email test@example.invalid
mkdir content dist
echo '/target/' > .gitignore
echo original > content/old.md
echo original > dist/index.html
cat > build <<'EOF'
#!/bin/sh
set -eu
[ -z "${GH_TOKEN:-}" ] && [ ! -e digest.sh ] || exit 2
mkdir -p target
touch target/build-cache
cp "content/digest-$day.md" dist/index.html
echo new > dist/new.html
case ${scenario:-} in
    extra) echo extra > extra.txt ;;
    staged) git mv content/old.md dist/old.html ;;
    edited) echo changed > content/old.md ;;
    broken) exit 3 ;;
esac
EOF
chmod +x build
git add .
git commit -qm base
base=$(git rev-parse HEAD)
git clone -q --bare . "$fixture/remote.git"
git remote add origin "$fixture/remote.git"
git switch -qc daily-digest
mkdir -p digest/deploy
cp "$src/publish.sh" digest/deploy/
cat > digest.sh <<'EOF'
#!/bin/sh
set -eu
[ -z "${GH_TOKEN:-}" ] && [ "$1" = "$day" ] || exit 2
touch "$fixture/generated"
[ "${scenario:-}" != failed ] || exit 3
mkdir -p target/digest-work
{
    if [ "${scenario:-}" != empty ]; then
        echo '## pick（小專案）'
        echo 'example/pick · ★ 1 · MIT · Linux'
        echo "內容：${scenario:-初稿}"
    fi
    echo '## 官方動態'
    echo '- anomalyco/demo：官方消息'
} > "target/digest-work/draft-$1.md"
cat > "target/digest-work/review-$1.md" <<'REVIEW'
| A | `example/pick` | 1 | 3 | 3 | 3 | 0 | 9 | 是 | 是（A） | 用語待修：數據 |
| B | `example/skip` | 0 | — | — | — | — | — | 否：評估失敗 | 否 | — |
| C | `org/demo` | 0 | — | — | — | — | — | 不評分、不排序 | 官方摘要評估失敗，僅列快照連結 | — |
## 排序名次與理由
### A 清單（1 個合格）
1. `example/pick`：可直接試用。
### B 清單（0 個合格）
無合格倉庫。
## 專案評估
### example/pick
- what：日曆。
- why：可匯出。
- limits：限本機。
## 分項理由與疑慮
不要放入 PR 的內容
REVIEW
if [ "${scenario:-}" = replace ]; then sed -i 's/日曆。/新版日曆。/' "target/digest-work/review-$1.md"; fi
for stage in 快照 篩選 GitHub 'Bedrock 評估' 'Bedrock 排序' '產生草稿與審稿表'; do
    echo "$stage：請求 1 次，失敗 0 次"
done
EOF
cat > "$fixture/bin/gh" <<'EOF'
#!/bin/sh
set -eu
[ "${GH_TOKEN:-}" = fake-token-for-local-test ] || exit 2
case "$*" in
    "pr list --repo blood-tw/blood.com.tw --state all --head digest/$day "*)
        [ "${scenario:-}" != query_error ] || exit 4
        if [ -f "$fixture/pr" ]; then
            oid=$(git --git-dir="$fixture/remote.git" rev-parse --verify -q "refs/heads/digest/$day" || echo missing)
            echo "17 ${state:-OPEN} main ${head:-digest/$day} $oid"
            if [ "${scenario:-}" = race ] && [ -f "$fixture/generated" ]; then
                git --git-dir="$fixture/remote.git" update-ref "refs/heads/digest/$day" refs/heads/main
            fi
        fi ;;
    "pr edit 17 --repo blood-tw/blood.com.tw --body-file "*)
        [ -f "$fixture/pr" ] || exit 5
        for last do :; done
        cp "$last" "$fixture/pr" ;;
    "pr create --repo blood-tw/blood.com.tw --base main --head digest/$day --title 專案精選日報 $day --body-file "*)
        [ ! -f "$fixture/pr" ] || exit 5
        for last do :; done
        cp "$last" "$fixture/pr" ;;
    *) exit 6 ;;
esac
EOF
chmod +x digest.sh "$fixture/bin/gh"
git add digest.sh digest
git commit -qm code
export day=2027-01-01
remote() { git --git-dir="$fixture/remote.git" "$@"; }
no_publish() {
    [ ! -f "$fixture/pr" ]
    [ "$(remote for-each-ref --format='%(refname)' refs/heads)" = refs/heads/main ]
    [ "$(remote rev-parse main)" = "$base" ]
}
run() { rm -f "$fixture/generated"; ./digest/deploy/publish.sh "$day" > "$fixture/log" 2>&1; }

scenario=empty run
grep -Fxq 本日停刊 "$fixture/log"
no_publish
echo '通過：只有官方動態時停刊'
day=$(TZ=UTC-8 date -d yesterday +%F) scenario=empty ./digest/deploy/publish.sh > "$fixture/log" 2>&1
grep -Fxq 本日停刊 "$fixture/log"
if ./digest/deploy/publish.sh 2027-02-29 > "$fixture/log" 2>&1; then exit 1; fi
no_publish
echo '通過：省略日期取臺灣昨天，無效日期會停止'
for reason in failed broken query_error extra edited staged; do
    if scenario=$reason run; then echo "預期應失敗：$reason" >&2; exit 1; fi
    case $reason in extra|edited|staged) grep -q '超出允許範圍' "$fixture/log" ;; esac
    no_publish
done
echo '通過：日報、建置、查詢失敗及越界的新檔、修改與已暫存更名都會停止'
DIGEST_DRY_RUN=1 run
no_publish
grep -Fxq "content/digest-$day.md" "$fixture/log"
grep -Fxq 'dist/new.html' "$fixture/log"
grep -Fxq 'PR 內文：' "$fixture/log"
if grep -Fq "$GH_TOKEN" "$fixture/log"; then exit 1; fi
echo '通過：試跑印出檔案清單和 PR 內文，未推送、未開 PR'

run
[ "$(remote rev-parse "digest/$day^")" = "$base" ]
[ "$(remote show -s --format=%an "digest/$day")" = 'blood-tw digest bot' ]
remote show "digest/$day:content/digest-$day.md" > "$fixture/article"
grep -Fq '[討論區](https://github.com/blood-tw/blood.com.tw/discussions)提出。' "$fixture/article"
for expected in '- `example/pick`' '1. `example/pick`：可直接試用。' 'what：日曆。' 'why：可匯出。' 'limits：限本機。' '用語待修：數據' 'example/skip' '官方摘要評估失敗' '請維護者審閱後再合併，合併即上線'; do
    grep -Fq -- "$expected" "$fixture/pr"
done
[ "$(grep -c '：請求' "$fixture/pr")" = 6 ]
if grep -Fq -e "$GH_TOKEN" -e '不要放入' "$fixture/pr"; then exit 1; fi
echo '通過：假遠端分支以 main 為基礎，作者、尾註、PR 標題及內文正確'
run
grep -q '遠端已有' "$fixture/log"
[ ! -f "$fixture/generated" ]
first=$(remote rev-parse "digest/$day")
for state in CLOSED MERGED; do
    export state
    DIGEST_REPLACE=1 run
    grep -Eq '已關閉|已合併' "$fixture/log"
    [ ! -f "$fixture/generated" ]
done
unset state
if head=main DIGEST_REPLACE=1 run; then exit 1; fi
[ ! -f "$fixture/generated" ]
mv "$fixture/pr" "$fixture/saved"
DIGEST_REPLACE=1 run
[ ! -f "$fixture/generated" ]
mv "$fixture/saved" "$fixture/pr"
DIGEST_REPLACE=1 DIGEST_DRY_RUN=1 scenario=replace run
[ "$(remote rev-parse "digest/$day")" = "$first" ]
grep -q 'what：日曆' "$fixture/pr"
DIGEST_REPLACE=1 scenario=replace run
[ "$(remote rev-parse "digest/$day")" != "$first" ]
[ "$(remote rev-parse "digest/$day^")" = "$base" ]
remote show "digest/$day:content/digest-$day.md" | grep -q '內容：replace'
grep -q 'what：新版日曆' "$fixture/pr"
if DIGEST_REPLACE=1 scenario=race run; then exit 1; fi
[ "$(remote rev-parse "digest/$day")" = "$base" ]
grep -q 'what：新版日曆' "$fixture/pr"
echo '通過：僅重做同分支的開啟中 PR，試跑不更新，遠端並行變更受 lease 保護'
remote update-ref -d "refs/heads/digest/$day"
run
grep -q '已有 PR #17' "$fixture/log"
[ ! -f "$fixture/generated" ]
[ "$(remote rev-parse main)" = "$base" ]
[ "$(git branch --show-current)" = daily-digest ]
[ -z "$(git status --porcelain)" ]
echo '通過：已有分支或只剩 PR 都不重開；main 與程式碼目錄未變動'
