#!/usr/bin/env bash
# .claude/hooks/on-stop.sh — Claude가 멈추려 할 때 scripts/check.sh를 돌린다. 실패하면 종료 코드 2로 되돌려 보내고, 세 번 되돌려 보낸 뒤에도 실패하면 멈추게 둔다.
# sstack이 관리하는 파일이다. install.sh --project를 다시 실행하면 템플릿으로 덮어쓰므로 고치지 않는다. 검사 내용은 scripts/check.sh에서 바꾼다.
# 종료 코드 1은 Claude Code가 훅 자체의 오류로 보고 Claude를 그냥 끝내므로, 검사 실패는 2로 바꾼다. 훅 출력은 10,000자 상한이 있어 실패 출력은 끝부분만 보낸다.
# 훅은 샌드박스 밖에서 돌기 때문에 기본은 클라우드 세션에서만 실행한다. 로컬에서도 돌리려면 SSTACK_STOP_CHECK_LOCAL=1을 둔다.
[ "${CLAUDE_CODE_REMOTE:-}" = "true" ] || [ "${SSTACK_STOP_CHECK_LOCAL:-}" = "1" ] || exit 0
cd "${CLAUDE_PROJECT_DIR:-.}" || exit 2
[ -f scripts/check.sh ] || exit 0
sid=$(sed -n 's/.*"session_id"[[:space:]]*:[[:space:]]*"\([^"]*\)".*/\1/p' | head -n1)
base="${TMPDIR:-/tmp}/sstack-stop-check-${sid:-unknown}"
if bash scripts/check.sh > "$base.log" 2>&1 < /dev/null; then rm -f "$base.tries" "$base.log"; exit 0; fi
echo try >> "$base.tries"
if [ "$(wc -l < "$base.tries")" -gt 3 ]; then
  rm -f "$base.tries"
  echo '{"systemMessage": "scripts/check.sh가 세 번 되돌려 보낸 뒤에도 실패했다. merge 전에 검사를 다시 돌린다."}'
  exit 0
fi
echo "scripts/check.sh 실패:" >&2
tail -n 80 "$base.log" | tail -c 8000 >&2
echo "검사가 틀렸거나 필요한 것에 접근할 수 없으면 우회하지 말고 무엇이 막는지 말한다." >&2
echo "Checks failed"
exit 2
