#!/usr/bin/env bash
# .claude/hooks/on-stop.sh — Claude가 멈추려 할 때 scripts/check.sh를 돌린다. 실패하면 종료 코드 2로 되돌려 보내고, 같은 세션에서 연속 세 번 실패하면 더 되돌리지 않는다.
# 종료 코드 1은 Claude Code가 훅 자체의 오류로 보고 Claude를 그냥 끝내므로, 검사 실패는 2로 바꾼다.
# 훅은 샌드박스 밖에서 돌기 때문에 기본은 클라우드 세션에서만 실행한다. 로컬에서도 돌리려면 SSTACK_STOP_CHECK_LOCAL=1을 둔다.
[ "${CLAUDE_CODE_REMOTE:-}" = "true" ] || [ "${SSTACK_STOP_CHECK_LOCAL:-}" = "1" ] || exit 0
cd "${CLAUDE_PROJECT_DIR:-.}" || exit 2
[ -f scripts/check.sh ] || exit 0
input=$(cat)
sid=$(printf '%s' "$input" | sed -n 's/.*"session_id"[[:space:]]*:[[:space:]]*"\([^"]*\)".*/\1/p' | head -n1)
count_file="${TMPDIR:-/tmp}/sstack-stop-check-${sid:-unknown}"
if bash scripts/check.sh >&2; then rm -f "$count_file"; exit 0; fi
n=$(( $(cat "$count_file" 2>/dev/null || echo 0) + 1 ))
if [ "$n" -ge 3 ]; then
  rm -f "$count_file"
  echo '{"systemMessage": "scripts/check.sh가 세 번 연속 실패해 더 되돌려 보내지 않았다. merge 전에 검사를 다시 돌린다."}'
  exit 0
fi
echo "$n" > "$count_file"
echo "Checks failed ($n/3)"
exit 2
