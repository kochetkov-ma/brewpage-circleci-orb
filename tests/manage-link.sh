#!/bin/sh
# Runs the publish script $1 against a fake curl: the manage link is printed only with the option on.
set -eu

script=$1
work=$(mktemp -d)
trap 'rm -rf "$work"' EXIT
mkdir "$work/bin"
cat > "$work/bin/curl" <<'EOF'
#!/bin/sh
while [ $# -gt 0 ]; do
  if [ "$1" = -o ]; then out=$2; fi
  shift
done
printf '{"id":"abc123","link":"https://brewpage.app/public/abc123","manageUrl":"https://brewpage.app/manage/k","ownerToken":"tok","namespace":"public","expiresAt":"2026-11-17T00:00:00Z"}' > "$out"
printf '201'
EOF
chmod +x "$work/bin/curl"
printf 'hello' > "$work/report.txt"

hidden='brewpage: manage link: not printed (private: anyone who has it can edit or delete); to get one, set show-manage-url to true or publish with an owner token'
shown='brewpage: manage link (private: anyone who has it can edit or delete): https://brewpage.app/manage/k'
failed=0

check() {
  option=$1
  : > "$work/out.env"
  PATH="$work/bin:$PATH" BREWPAGE_PATH="$work/report.txt" BREWPAGE_SHOW_MANAGE_URL="$option" \
    BREWPAGE_OUTPUT_FILE="$work/out.env" sh "$script" > "$work/log" 2>&1
  cat > "$work/expected" <<EOF
brewpage: publishing $work/report.txt (file) to https://brewpage.app
brewpage: link: https://brewpage.app/public/abc123
$2
brewpage: expires: 2026-11-17T00:00:00Z
brewpage: tip: set an owner token secret to keep your publications under one owner
BREWPAGE_LINK=https://brewpage.app/public/abc123
BREWPAGE_ID=abc123
BREWPAGE_NAMESPACE=public
BREWPAGE_EXPIRES_AT=2026-11-17T00:00:00Z
EOF
  cat "$work/log" "$work/out.env" > "$work/actual"
  if cmp -s "$work/expected" "$work/actual"; then
    echo "ok: option '$option'"
  else
    echo "FAIL: option '$option', got:"
    cat "$work/actual"
    failed=1
  fi
}

check '' "$hidden"
check false "$hidden"
check 0 "$hidden"
check true "$shown"
check 1 "$shown"
exit "$failed"
