#!/usr/bin/env bash
# tests/smoke.sh — install.sh·훅·git 훅을 Claude Code 없이 직접 실행해 확인한다(macOS·Windows Git Bash·Linux).
# 사용: bash tests/smoke.sh                 모든 단계를 새 임시 폴더에서 실행
#       bash tests/smoke.sh <단계>          SMOKE_DIR 폴더에서 한 단계만(CI가 단계별로 부른다)
# 단계: setup install hooks project git_hooks. 진짜 HOME은 건드리지 않고 $SMOKE_DIR/home을 HOME으로 쓴다.
# 필요한 것: git, jq, PyYAML이 있는 Python.
set -euo pipefail
up() { if command -v cygpath >/dev/null; then cygpath -u "$1"; else printf '%s' "$1"; fi; }    # Windows 경로 → Git Bash 경로
nat() { if command -v cygpath >/dev/null; then cygpath -w "$1"; else printf '%s' "$1"; fi; }   # 훅 입력에 들어가는 OS 경로
src=$(cd "$(dirname "$0")/.." && pwd)
if [ -n "${SMOKE_DIR:-}" ]; then W=$(up "$SMOKE_DIR")
elif [ $# -gt 0 ]; then echo "단계 하나만 돌리려면 SMOKE_DIR을 정한다: SMOKE_DIR=<폴더> bash tests/smoke.sh $1" >&2; exit 2
else W=$(mktemp -d); all=1; fi
mkdir -p "$W"
# pip install --user로 넣은 PyYAML은 HOME 아래(사용자 site)에 있다. 가짜 HOME으로 바꿔도 찾도록 원래 위치를 고정한다.
if [ -z "${PYTHONUSERBASE:-}" ]; then
  for c in python3 python; do b=$("$c" -m site --user-base 2>/dev/null) && [ -n "$b" ] && { export PYTHONUSERBASE="$b"; break; }; done
fi
export HOME="$W/home"; H="$HOME/agent-harness"

setup() {
  mkdir -p "$HOME"; rm -rf "$H"; cp -R "$src" "$H"
  echo "OK setup ($W)"
}

install() {
  bash "$H/install.sh" --host claude --yes
  [ -L "$HOME/.claude/skills/spec" ] || { echo "FAIL: skill 폴더 링크가 링크로 보이지 않음"; exit 1; }
  [ -f "$HOME/.claude/skills/spec/SKILL.md" ] || { echo "FAIL: skill 링크가 원본을 가리키지 않음"; exit 1; }
  [ -L "$HOME/.claude/CLAUDE.md" ] && [ -f "$HOME/.claude/CLAUDE.md" ] || { echo "FAIL: CLAUDE.md 파일 링크"; exit 1; }
  jq -e '.sandbox.enabled == true and (.sandbox | has("failIfUnavailable") | not)' "$HOME/.claude/settings.json" >/dev/null || { echo "FAIL: sandbox 설정"; exit 1; }
  py=$(jq -r '.hooks.PostToolUse[0].hooks[0].command' "$HOME/.claude/settings.json" | cut -d' ' -f1)
  "$py" -c 'import yaml' || { echo "FAIL: 훅의 Python 명령($py)으로 yaml을 못 읽음"; exit 1; }
  out=$(bash "$H/install.sh" --host claude --yes)
  echo "$out" | grep -q '백업' && { echo "FAIL: 다시 실행했는데 백업이 생김"; echo "$out"; exit 1; }
  # 다른 도구(herdr 등)의 훅과 사용자가 정한 값은 남기고, sstack 훅은 하나만 있어야 한다
  C="$HOME/.claude/settings.json"
  jq '.model="opus" | .permissions.defaultMode="acceptEdits" | .permissions.deny=["Read(./mine)"] | .hooks.SessionStart += [{"hooks":[{"type":"command","command":"herdr-hook"}]}] | .hooks.PreCompact[0].hooks[0].command="bash \"$HOME/.claude/hooks/pre-compact.sh\" --old"' "$C" > "$C.t" && mv "$C.t" "$C"
  bash "$H/install.sh" --host claude > "$W/o.txt"; grep -q '아직 쓰지 않았다' "$W/o.txt" || { echo "FAIL: --yes 없이 설정을 씀"; exit 1; }
  bash "$H/install.sh" --host claude --yes > "$W/o.txt"
  jq -e '.model=="opus" and .permissions.defaultMode=="acceptEdits" and (.permissions.deny|index("Read(./mine)")!=null and index("Bash(git clean *)")!=null)
    and ([.hooks.SessionStart[].hooks[].command]|length==2 and any(.=="herdr-hook")) and ([.hooks.PreCompact[].hooks[].command]|length==1 and (.[0]|endswith("--old")|not))' "$C" >/dev/null || { echo "FAIL: 사용자 설정 병합"; cat "$C"; exit 1; }
  bash "$H/install.sh" --host claude --yes | grep '백업' && { echo "FAIL: 병합 뒤 다시 실행했는데 백업이 생김"; exit 1; }
  bash "$H/install.sh" --host codex --yes
  bash "$H/install.sh" --host agy
  [ -f "$HOME/.agents/skills/spec/SKILL.md" ] && [ -f "$HOME/.gemini/config/skills/spec/SKILL.md" ] || { echo "FAIL: codex/agy skill 링크"; exit 1; }
  if bash "$H/install.sh" --host </dev/null; then echo "FAIL: 인자 없는 --host가 성공함"; exit 1; fi
  [ -d "$H/.state" ] || { echo "FAIL: .state 폴더"; exit 1; }
  echo "OK install"
}

hooks() {
  R="$W/r"; mkdir -p "$R/sub" && cd "$R"
  git init -q -b main && git config user.email t@t && git config user.name t && git commit -q --allow-empty -m init
  git checkout -qb worktree-feat/x && mkdir -p intent spec plan units && : > .sstack
  printf '## 원하는 결과\r\n가입한 사람만 로그인한다\r\n' > intent/feat-x.md                       # CRLF 문서
  printf '## 작업 순서\n- [x] 1. 가\n  - [ ] 하위 항목은 세지 않음\n- [ ] 2. 나 확인: 테스트\n' > plan/feat-x.md
  out=$(jq -n --arg cwd "$(nat "$R/sub")" '{source:"compact",cwd:$cwd}' | bash "$HOME/.claude/hooks/session-start.sh")
  for want in 'intent intent/feat-x.md' '목표: 가입한 사람만 로그인한다' '1/2 항목 체크됨' '체크되지 않은 첫 항목: 2. 나'; do
    echo "$out" | grep -qF -- "$want" || { echo "FAIL: compact 출력에 '$want' 없음"; echo "$out"; exit 1; }
  done
  out=$(jq -n --arg cwd "$(nat "$R")" '{cwd:$cwd}' | bash "$HOME/.claude/hooks/pre-compact.sh")
  echo "$out" | grep -q 'spec/feat-x.md' || { echo "FAIL: pre-compact"; echo "$out"; exit 1; }
  # 여러 PR로 나눈 기능: 브랜치 이름과 단위 이름이 달라도 --set-name으로 연결하면 단위 문서를 찾는다
  git checkout -qb feat/u1
  printf '| 단위 | 범위 | 의존 | 상태 |\n|---|---|---|---|\n| big-1-a | a | - |완료|\n| big-2-b | b | big-1-a | 진행 |\n' > units/big.md
  printf '상위: intent/big.md, units/big.md\n\n## 요구\n' > spec/big-2-b.md && printf '## 원하는 결과\n큰 기능\n' > intent/big.md
  [ "$(bash "$H/core/scripts/work-docs.sh" --name | tr -d '\r')" = feat-u1 ] || { echo "FAIL: --name 기본값"; exit 1; }
  bash "$H/core/scripts/work-docs.sh" --set-name big-2-b > /dev/null
  [ "$(bash "$H/core/scripts/work-docs.sh" --name | tr -d '\r')" = big-2-b ] || { echo "FAIL: --set-name"; exit 1; }
  out=$(jq -n --arg cwd "$(nat "$R")" '{source:"compact",cwd:$cwd}' | bash "$HOME/.claude/hooks/session-start.sh")
  for want in 'units units/big.md' 'intent intent/big.md' '목표: 큰 기능' '단위 진행: 1/2 완료'; do
    echo "$out" | grep -qF -- "$want" || { echo "FAIL: 단위 compact 출력에 '$want' 없음"; echo "$out"; exit 1; }
  done
  # 단위 표가 intent의 '## 단위' 섹션에 있는 기능(CRLF)
  git checkout -qb big3-1-a; printf '상위: intent/big3.md\n\n## 요구\n' > spec/big3-1-a.md
  printf '## 원하는 결과\r\n표가 든 기능\r\n\r\n## 단위\r\n| 단위 | 범위 | 의존 | 상태 |\r\n|---|---|---|---|\r\n| big3-1-a | a | - | 완료 |\r\n| big3-2-b | b | - | 대기 |\r\n| big3-3-c | c | - | 진행 |\r\n' > intent/big3.md
  out=$(jq -n --arg cwd "$(nat "$R")" '{source:"clear",cwd:$cwd}' | bash "$HOME/.claude/hooks/session-start.sh")
  for want in 'intent intent/big3.md' '목표: 표가 든 기능' '단위 진행: 1/3 완료'; do
    echo "$out" | grep -qF -- "$want" || { echo "FAIL: intent 단위 표 출력에 '$want' 없음"; echo "$out"; exit 1; }
  done
  git checkout -q worktree-feat/x
  [ "$(bash "$H/core/scripts/work-docs.sh" --name | tr -d '\r')" = feat-x ] || { echo "FAIL: 다른 브랜치는 그 브랜치 이름을 써야 한다"; exit 1; }
  git checkout -q feat/u1
  [ "$(bash "$H/core/scripts/work-docs.sh" --name | tr -d '\r')" = big-2-b ] || { echo "FAIL: 연결은 브랜치마다 남아야 한다"; exit 1; }
  out=$(jq -n --arg cwd "$(nat "$R")" '{source:"clear",cwd:$cwd}' | bash "$HOME/.claude/hooks/session-start.sh")
  echo "$out" | grep -qF 'spec spec/big-2-b.md' || { echo "FAIL: clear 출력에 작업 문서 경로 없음"; echo "$out"; exit 1; }
  git checkout -qb solo; printf '## 문제\nx\n\n## 원하는 결과\n혼자 쓰는 목표\n' > spec/solo.md
  out=$(jq -n --arg cwd "$(nat "$R")" '{source:"clear",cwd:$cwd}' | bash "$HOME/.claude/hooks/session-start.sh")
  echo "$out" | grep -qF '목표: 혼자 쓰는 목표' || { echo "FAIL: spec만 있는 작업의 목표"; echo "$out"; exit 1; }
  git checkout -qb plan-only; printf '## 완료 기준\n- a\n\n## 작업 순서\n- [ ] 1. 가\n' > plan/plan-only.md
  out=$(jq -n --arg cwd "$(nat "$R")" '{source:"compact",cwd:$cwd}' | bash "$HOME/.claude/hooks/session-start.sh")
  echo "$out" | grep -qF '0/1 항목 체크됨' || { echo "FAIL: plan만 있는 작업"; echo "$out"; exit 1; }
  git checkout -qb no-docs; out=$(jq -n --arg cwd "$(nat "$R")" '{source:"clear",cwd:$cwd}' | bash "$HOME/.claude/hooks/session-start.sh")
  [ -z "$out" ] || { echo "FAIL: 문서가 없는데 clear에서 출력함: $out"; exit 1; }
  git checkout -q worktree-feat/x
  printf '2026-10-01\r\nmodel-x\r\n' > "$H/.state/last-audit"; rm -f "$H/.state/audit-notified"
  got=""
  for d in 2026-12-01 2026-12-02 2026-12-03 2026-12-04 2026-12-10 2026-12-11; do
    o=$(echo '{"source":"startup","model":"model-x"}' | HARNESS_TODAY=$d bash "$HOME/.claude/hooks/session-start.sh")
    printf '%s' "$o" | jq -e .systemMessage >/dev/null 2>&1 && got="${got}1" || got="${got}0"   # 사용자 알림만 센다
  done
  [ "$got" = 110101 ] || { echo "FAIL: 다시 알리기 간격 기대 110101, 실제 $got"; exit 1; }
  rm -f "$H/.state/audit-notified"
  o=$(echo '{"source":"startup","model":"model-y"}' | HARNESS_TODAY=2026-10-02 bash "$HOME/.claude/hooks/session-start.sh")
  echo "$o" | jq -r .systemMessage | grep -q 'model-x → model-y' || { echo "FAIL: 모델 변경 알림 문구: $o"; exit 1; }
  rm -f "$H/.state/audit-notified"                             # 터미널이 아닌 앱에서는 에이전트에게 알림을 전하게 한다
  o=$(echo '{"source":"startup","model":"model-y"}' | CLAUDE_CODE_ENTRYPOINT=t3-code HARNESS_TODAY=2026-10-02 bash "$HOME/.claude/hooks/session-start.sh")
  c=$(printf '%s' "$o" | jq -r .hookSpecificOutput.additionalContext); case "$c" in *"첫 답 끝에"*) ;; *) echo "FAIL: 앱 세션의 점검 알림: $c"; exit 1 ;; esac
  rm -f "$H/.state/last-audit" "$H/.state/audit-notified"      # 첫 실행: 기록 파일이 없을 때만 알림 없이 기준을 적는다
  o=$(echo '{"source":"startup","model":"model-x"}' | HARNESS_TODAY=2026-12-01 bash "$HOME/.claude/hooks/session-start.sh")
  [ -z "$o" ] || { echo "FAIL: 첫 실행에서 알림이 뜸: $o"; exit 1; }
  [ "$(tr -d '\r' < "$H/.state/last-audit" | paste -sd' ' -)" = "2026-12-01 model-x" ] || { echo "FAIL: 첫 실행 기준 기록"; cat "$H/.state/last-audit"; exit 1; }
  printf '2026-11-25\r\n' > "$H/.state/last-audit"                  # 모델 없이 시작했던 기록: 모델만 더하고 날짜는 그대로
  o=$(echo '{"source":"startup","model":"model-x"}' | HARNESS_TODAY=2026-12-01 bash "$HOME/.claude/hooks/session-start.sh")
  [ -z "$o" ] || { echo "FAIL: 모델 추가 때 알림이 뜸: $o"; exit 1; }
  [ "$(tr -d '\r' < "$H/.state/last-audit" | paste -sd' ' -)" = "2026-11-25 model-x" ] || { echo "FAIL: 모델 추가 기록"; cat "$H/.state/last-audit"; exit 1; }
  printf '%s\r\nmodel-x\r\n' "$(date +%F)" > "$H/.state/last-audit"; rm -f "$H/.state/audit-notified"
  out=$(echo '{"source":"startup","model":"model-x"}' | bash "$HOME/.claude/hooks/session-start.sh")
  [ -z "$out" ] || { echo "FAIL: CRLF 점검 기록에서 알림이 뜸: $out"; exit 1; }
  printf '2026-01-01\nmodel-x\n' > "$H/.state/last-audit"; echo model-y > "$H/.state/last-model"
  HOME="$HOME" bash "$H/core/scripts/audit-done.sh" >/dev/null
  [ "$(tail -n1 "$H/.state/last-audit")" = model-y ] || { echo "FAIL: audit-done 모델 기록"; cat "$H/.state/last-audit"; exit 1; }
  out=$(echo '{"source":"startup","model":"model-y"}' | bash "$HOME/.claude/hooks/session-start.sh")
  [ -z "$out" ] || { echo "FAIL: audit-done 뒤에도 알림이 뜸: $out"; exit 1; }
  mkdir -p "$R/bad" && printf -- '---\nname: Bad_Name\ndescription: x\n---\n' > "$R/bad/SKILL.md"
  py=$(jq -r '.hooks.PostToolUse[0].hooks[0].command' "$HOME/.claude/settings.json" | cut -d' ' -f1)
  set +e; jq -n --arg f "$(nat "$R/bad/SKILL.md")" '{tool_input:{file_path:$f}}' | "$py" "$HOME/.claude/hooks/check-skill.py" --hook; rc=$?; set -e
  [ "$rc" = 2 ] || { echo "FAIL: check-skill 훅 종료 코드 $rc"; exit 1; }
  echo "OK hooks"
}

project() {
  R="$W/apply"; mkdir -p "$R/p" "$R/l"
  cd "$R/p" && git init -q -b main && git config user.email t@t && git config user.name t && git commit -q --allow-empty -m i
  bash "$H/install.sh" --project > out1.txt; cat out1.txt
  for f in AGENTS.md CLAUDE.md .claude/settings.json .claude/hooks/on-stop.sh scripts/check.sh .sstack; do [ -e "$f" ] || { echo "FAIL: --project가 $f 를 만들지 않음"; exit 1; }; done
  # 예전 버전이 넣은 commit-msg 훅은 지우고, 사용자가 만든 훅은 그대로 둔다
  mkdir .githooks; printf '#!/usr/bin/env bash\n# core/git-hooks/commit-msg → 각 repo .githooks/commit-msg\n' > .githooks/commit-msg; git config core.hooksPath .githooks
  bash "$H/install.sh" --project >/dev/null; { [ ! -e .githooks ] && [ -z "$(git config --local --get core.hooksPath)" ]; } || { echo "FAIL: 예전 commit-msg 훅을 지우지 않음"; exit 1; }
  mkdir .githooks; printf '#!/bin/sh\n# mine\n' > .githooks/commit-msg; git config core.hooksPath .githooks
  bash "$H/install.sh" --project >/dev/null; { [ -e .githooks/commit-msg ] && [ "$(git config --local --get core.hooksPath)" = .githooks ]; } || { echo "FAIL: 사용자 훅을 지움"; exit 1; }
  rm -r .githooks; git config --local --unset core.hooksPath
  [ "$(bash "$H/core/scripts/work-docs.sh" | tr -d '\r')" = "$(git rev-parse --show-toplevel)" ] || { echo "FAIL: repo 모드 작업 문서 폴더"; exit 1; }
  # Stop 훅: 실패하면 2, 세 번 되돌린 뒤 네 번째 실패는 0(systemMessage). 끄기, 통과한 뒤 그대로면 건너뜀, 기본 브랜치와 같으면 건너뜀
  st() { local id=$1; shift; printf '{"session_id":"smoke-%s","stop_hook_active":false}' "$id" | env -u SSTACK_STOP_CHECK CLAUDE_PROJECT_DIR="$PWD" TMPDIR="$W" "$@" bash .claude/hooks/on-stop.sh >/dev/null 2>&1 && echo 0 || echo $?; }
  bash scripts/check.sh >/dev/null || { echo "FAIL: 빈 check.sh가 실패"; exit 1; }
  printf 'exit 1\n' > scripts/check.sh
  [ "$(st a SSTACK_STOP_CHECK=0)" = 0 ] || { echo "FAIL: SSTACK_STOP_CHECK=0인데 검사를 돌림"; exit 1; }
  r="$(st b) $(st b) $(st b) $(st b)"
  [ "$r" = "2 2 2 0" ] || { echo "FAIL: Stop 훅 실패 처리: $r"; exit 1; }
  printf 'echo x >> "%s/runs"\n' "$W" > scripts/check.sh; rm -f "$W/runs"
  { [ "$(st d)$(st d)" = 00 ] && [ "$(grep -c . "$W/runs")" = 1 ]; } || { echo "FAIL: 바뀐 것이 없는데 검사를 다시 돌림"; exit 1; }
  echo 1 > new.txt; st d >/dev/null; echo 2 > new.txt; st d >/dev/null; rm new.txt
  [ "$(grep -c . "$W/runs")" = 3 ] || { echo "FAIL: 새 파일이 바뀌었는데 검사를 건너뜀"; exit 1; }
  printf 'exit 1\n' > scripts/check.sh; git add -A && git commit -qm all
  git update-ref refs/remotes/origin/main HEAD && git symbolic-ref refs/remotes/origin/HEAD refs/remotes/origin/main
  [ "$(st e)" = 0 ] || { echo "FAIL: 기본 브랜치와 같은데 검사를 돌림"; exit 1; }
  git commit -q --allow-empty -m next; [ "$(st e)" = 2 ] || { echo "FAIL: 기본 브랜치보다 앞선 커밋을 검사하지 않음"; exit 1; }
  cp "$H/core/templates/project/scripts/check.sh" scripts/check.sh
  # 명령을 찾지 못하면(127) 되돌려 보내지 않는다. OS 경로 형식의 CLAUDE_PROJECT_DIR(Windows는 C:\...)로도 돈다
  bash "$H/install.sh" --project --check 'no-such-command-sstack' > "$W/o.txt"; grep -q '채움: scripts/check.sh' "$W/o.txt" || { echo "FAIL: --check가 채우지 않음"; exit 1; }
  [ "$(st f)" = 0 ] || { echo "FAIL: 없는 명령에서 되돌려 보냄"; exit 1; }
  cp "$H/core/templates/project/scripts/check.sh" scripts/check.sh
  bash "$H/install.sh" --project --check "echo 'it'\\''s ok' >> q.txt" --check 'false' > "$W/o.txt"
  p=$(nat "$PWD"); set +e; printf '{"session_id":"smoke-g"}' | env -u SSTACK_STOP_CHECK CLAUDE_PROJECT_DIR="$p" TMPDIR="$W" bash "$p/.claude/hooks/on-stop.sh" 2> "$W/err.txt" >/dev/null; rc=$?; set -e
  { [ "$rc" = 2 ] && grep -q -- '- false' "$W/err.txt" && [ "$(cat q.txt)" = "it's ok" ]; } || { echo "FAIL: --check 명령 실행(rc=$rc)"; cat "$W/err.txt" scripts/check.sh; exit 1; }
  bash "$H/install.sh" --project --check 'true' > "$W/o.txt"; grep -q '건너뜀: --check' "$W/o.txt" || { echo "FAIL: 이미 있는 검사를 --check로 바꿈"; exit 1; }
  rm -f q.txt; cp "$H/core/templates/project/scripts/check.sh" scripts/check.sh
  n=$(bash "$H/install.sh" --project | grep -c '추가\|만듦\|갱신' || true); [ "$n" = 0 ] || { echo "FAIL: 다시 실행했는데 바뀐 것이 $n 개"; exit 1; }
  # 이미 있는 settings.json: 사용자 항목은 두고 템플릿의 deny·Stop 훅 중 빠진 것만 더한다. 다시 실행하면 바뀌지 않는다. on-stop.sh가 템플릿과 다르면 새로 복사한다.
  printf '{"permissions":{"deny":["Read(./x)","Bash(git clean *)"]},"hooks":{"Stop":[{"hooks":[{"type":"command","command":"echo mine"}]}]},"model":"opus"}' > .claude/settings.json
  echo "# 고친 내용" >> .claude/hooks/on-stop.sh
  o=$(bash "$H/install.sh" --project); printf '%s\n' "$o" | grep -q '갱신: .claude/settings.json' || { echo "FAIL: 기존 settings.json에 템플릿 항목을 더하지 않음"; exit 1; }
  [ "$(jq -r '.model' .claude/settings.json)" = opus ] && jq -e '.permissions.deny | index("Read(./x)") and index("Bash(git restore *)")' .claude/settings.json >/dev/null \
    && [ "$(jq '[.permissions.deny[] | select(. == "Bash(git clean *)")] | length' .claude/settings.json)" = 1 ] \
    && [ "$(jq '[.hooks.Stop[].hooks[].command] | length' .claude/settings.json)" = 2 ] || { echo "FAIL: settings.json 병합 결과"; cat .claude/settings.json; exit 1; }
  cmp -s .claude/hooks/on-stop.sh "$H/core/templates/project/claude/hooks/on-stop.sh" || { echo "FAIL: on-stop.sh를 템플릿으로 갱신하지 않음"; exit 1; }
  n=$(bash "$H/install.sh" --project | grep -c '추가\|만듦\|갱신' || true); [ "$n" = 0 ] || { echo "FAIL: 병합 뒤 다시 실행했는데 바뀐 것이 $n 개"; exit 1; }
  # 예전 units 파일: intent의 '## 단위'로 옮기고 spec·plan의 경로를 고친다. intent가 없거나 이미 표가 있으면 그대로 둔다. 다시 실행하면 바뀌지 않는다
  allcr() { [ "$(tr -dc '\r' < "$1" | wc -c)" -eq "$(tr -dc '\n' < "$1" | wc -c)" ]; }   # 모든 줄이 CRLF인지
  mkdir -p units intent spec plan
  printf '# old\n\n## 원하는 결과\n목표' > intent/old.md; printf '# old 단위\n\n공통 조건\n\n| 단위 | 범위 | 의존 | 상태 |\n|---|---|---|---|\n| old-1-a | a & b \\\\| c | - | 완료 |\n| old-2-b | b | 1 | 대기 |\n\n## 메모\n- m\n' > units/old.md
  printf '## 원하는 결과\r\n목표\r\n' > intent/crlf.md; printf '| 단위 | 범위 | 의존 | 상태 |\r\n|---|---|---|---|\r\n| crlf-1-a | a | - | 대기 |\r\n' > units/crlf.md
  echo x > units/no-intent.md; printf '## 단위\n있음\n' > intent/dup.md; echo y > units/dup.md
  printf '상위: intent/old.md, units/old.md\n\n## 요구\n- units/old.md의 1번, subunits/old.md\n' > spec/old-1-a.md; printf '상위: `intent/crlf.md`, `units/crlf.md`\r\n\r\n## 요구\r\n' > spec/crlf-1-a.md
  echo '- `units/old.md`의 1단위를 완료로, `units/dup.md`는 그대로' > plan/old-1-a.md
  bash "$H/install.sh" --project > "$W/o.txt"
  { [ ! -e units/old.md ] && [ ! -e units/crlf.md ] && [ "$(cat units/no-intent.md units/dup.md | paste -sd, -)" = x,y ]; } || { echo "FAIL: units 옮기기 대상"; cat "$W/o.txt"; exit 1; }
  { [ "$(sed -n 1p spec/old-1-a.md)" = '상위: intent/old.md' ] && grep -qxF -- '- intent/old.md의 1번, subunits/old.md' spec/old-1-a.md && [ "$(sed -n 1p spec/crlf-1-a.md | tr -d '\r')" = '상위: `intent/crlf.md`' ] && allcr spec/crlf-1-a.md && grep -qxF -- '- `intent/old.md`의 1단위를 완료로, `units/dup.md`는 그대로' plan/old-1-a.md; } || { echo "FAIL: 작업 문서의 units 경로"; cat spec/*.md plan/*.md; exit 1; }
  { grep -qxF '| old-1-a | a & b \\| c | - | 완료 |' intent/old.md && grep -qx '### 메모' intent/old.md && grep -qx '목표' intent/old.md && ! grep -q '^# old 단위' intent/old.md && allcr intent/crlf.md && [ "$(tr -dc '\r' < intent/old.md | wc -c)" -eq 0 ]; } || { echo "FAIL: intent 단위 표"; cat intent/old.md intent/crlf.md; exit 1; }
  git switch -qc old-1-a; o=$(jq -n --arg cwd "$(nat "$PWD")" '{source:"clear",cwd:$cwd}' | bash "$HOME/.claude/hooks/session-start.sh"); echo "$o" | grep -qF '단위 진행: 1/2 완료' || { echo "FAIL: 옮긴 뒤 단위 진행"; echo "$o"; exit 1; }
  s1=$(cat intent/*.md spec/*.md | cksum); bash "$H/install.sh" --project > "$W/o.txt"; { [ "$s1" = "$(cat intent/*.md spec/*.md | cksum)" ] && ! grep -q '옮김' "$W/o.txt"; } || { echo "FAIL: units를 옮긴 뒤 다시 실행했는데 바뀜"; exit 1; }
  cd "$R/l" && git init -q -b main && git config user.email t@t && git config user.name t && git commit -q --allow-empty -m i
  git remote add origin https://github.com/team/app.git
  bash "$H/install.sh" --project --local
  [ -z "$(git status --short)" ] || { echo "FAIL: --local이 repo에 파일을 만듦"; git status --short; exit 1; }
  b=$(bash "$H/core/scripts/work-docs.sh" | tr -d '\r'); [ -d "$b/intent" ] || { echo "FAIL: --local 작업 문서 폴더: $b"; exit 1; }
  git remote set-url origin git@github.com:team/app.git
  [ "$(bash "$H/core/scripts/work-docs.sh" | tr -d '\r')" = "$b" ] || { echo "FAIL: SSH origin이 다른 폴더"; exit 1; }
  grep -qx '.claude/worktrees/' .git/info/exclude || { echo "FAIL: info/exclude"; exit 1; }
  echo "OK repo apply"
}

git_hooks() {
  cd "$H" && git config core.hooksPath .githooks && git config user.email t@t && git config user.name t
  mkdir -p core/skills/zz-bad && printf -- '---\nname: Bad\n---\n' > core/skills/zz-bad/SKILL.md && git add core/skills/zz-bad
  if git commit -qm bad 2>/dev/null; then echo "FAIL: pre-commit이 막지 않음"; exit 1; fi
  echo "OK git hooks"
}

if [ -n "${all:-}" ]; then
  for st in setup install hooks project git_hooks; do (cd "$W" && "$st"); done
  echo "모두 통과 ($W)"
else
  [ $# -eq 1 ] || { echo "사용: SMOKE_DIR=<폴더> bash tests/smoke.sh <setup|install|hooks|project|git_hooks>" >&2; exit 2; }
  case "$1" in setup|install|hooks|project|git_hooks) cd "$W"; "$1" ;; *) echo "모르는 단계: $1" >&2; exit 2 ;; esac
fi
