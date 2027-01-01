#!/bin/sh
set -eu
cd "$(dirname "$0")"

usage() {
    echo '用法：./digest.sh [YYYY-MM-DD]（預設為臺灣時間昨天）' >&2
    exit 2
}

[ "$#" -le 1 ] || usage
if [ "$#" -eq 1 ]; then
    case $1 in
        [0-9][0-9][0-9][0-9]-[0-9][0-9]-[0-9][0-9]) ;;
        *) usage ;;
    esac
fi

mkdir -p target
# 日期和後續階段共用的兩行請求檔必須屬於同一次執行。
exec 9>target/digest.lock
flock -n 9 || { echo '無法鎖定日報工作目錄，請確認沒有其他日報工作正在執行。' >&2; exit 1; }
printf '%s\n' "${1-}" > target/digest-date.txt
export BLOOD_OFFLINE=1

stage() {
    echo "執行：$1" >&2
    if result=$(cd "$2" && blood run 2>&1); then
        if [ -n "$result" ]; then printf '%s\n' "$result"; fi
    else
        code=$?
        printf '%s失敗（狀態碼 %s）：\n%s\n' "$1" "$code" "$result" >&2
        exit "$code"
    fi
}

snapshot=$(stage '抓快照' digest/snapshot)
stage '篩選' digest
readmes=$(stage '抓 README' digest/readmes)
writer=$(stage '評估與排序、產生草稿' digest/write)

printf '%s\n' '日報摘要' "$snapshot" '篩選：請求 0 次，失敗 0 次' "$readmes" "$writer" '產生草稿與審稿表：請求 0 次，失敗 0 次'
