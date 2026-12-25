#!/usr/bin/env bash
# core/hooks/session-start.sh — SessionStart (Claude Code matcher: startup|compact|clear, Codex: compact)
# compact·clear: 지금 작업의 문서 경로, 목표 한 줄, plan 진행과 다음 항목, 단위 진행, 최근 커밋을 넣는다(spec 승인 뒤 /clear하고 바로 구현을 시작할 수 있게)
# startup: 처음 보는 모델이면 예전 모델용 지침을 점검하라고 한 번 알린다
input=$(cat)
field() { printf '%s' "$input" | jq -r "$1 // empty" 2>/dev/null | tr -d '\r'; }   # Windows jq.exe는 줄바꿈을 CRLF로 낼 수 있다
src=$(field .source); cwd=$(field .cwd); [ -n "$cwd" ] || cwd=$PWD

if [ "$src" = compact ] || [ "$src" = clear ]; then
  root=$(git -C "$cwd" rev-parse --show-toplevel 2>/dev/null) || exit 0     # git 저장소가 아니면 조용히 끝냄
  base=$(bash "$HOME/agent-harness/core/scripts/work-docs.sh" "$root") || exit 0   # 작업 문서를 쓰지 않는 repo
  [ "$base" = "$root" ] && loc="" || loc="$base/"                            # repo 밖(--local)이면 절대 경로로 보여 준다
  name=$(bash "$HOME/agent-harness/core/scripts/work-docs.sh" --name "$root") || exit 0   # detached HEAD
  sp="$base/spec/$name.md"; pl="$base/plan/$name.md"
  # 여러 PR로 나눈 기능이면 spec 첫 줄들에 상위 intent 경로가 있다(예전 작업이면 units 경로도). 없으면 같은 이름의 intent를 쓴다.
  up() { [ -f "$sp" ] && head -n 5 "$sp" | tr -d '\r' | grep -oE "$1/[^ \`,]+\.md" | head -n1; }
  it=$(up intent); it=${it:-intent/$name.md}; un=$(up units)
  if [ ! -f "$base/$it" ] && [ ! -f "$sp" ] && [ ! -f "$pl" ]; then
    [ "$src" = clear ] && exit 0                                             # 비운 뒤에는 문서가 있을 때만 알린다
    def=$(git -C "$root" symbolic-ref --short refs/remotes/origin/HEAD 2>/dev/null); def=${def#origin/}
    [ "$(git -C "$root" branch --show-current)" = "${def:-main}" ] && exit 0   # 기본 브랜치에서는 출력하지 않음
    echo "현재 작업($name)에 맞는 spec 파일이 없다. 작업 문서는 ${loc}spec/ 아래에 있다."; exit 0
  fi
  # 다른 하네스처럼 현재 위치(진행·다음 할 일·목표 한 줄)와 문서 경로만 넣고, 문서 본문은 넣지 않는다.
  # plan mode의 plan은 Claude Code가 compaction 뒤 디스크에서 다시 넣는다(공식 문서).
  docs=""; for k in "intent $it" "units $un" "spec spec/$name.md" "plan plan/$name.md"; do   # 있는 문서만 적는다
    set -- $k; [ -n "${2:-}" ] && [ -f "$base/$2" ] && docs="${docs:+$docs, }$1 ${loc}$2"
  done
  echo "현재 작업은 $name 이다. 작업 문서 본문은 지금 대화에 없다. 문서: $docs. 문서끼리 다르면 승인된 spec이 우선이다."
  gf="$base/$it"; [ -f "$gf" ] || gf=$sp                                      # PR 하나짜리 작업은 spec에 원하는 결과가 있다
  goal=$([ -f "$gf" ] && awk '{sub(/\r$/,"")} /^## 원하는 결과/{p=1;next} /^## /{p=0} p && NF{print; exit}' "$gf")
  [ -n "$goal" ] && echo "목표: ${goal:0:300}"
  if [ -f "$pl" ]; then
    items=$(awk '{sub(/\r$/,"")} /^## 작업 순서/{p=1;next} /^## /{p=0} p' "$pl" | grep -E '^- \[[ xX]\]')   # 들여쓴 하위 항목은 세지 않는다
    total=$(printf '%s\n' "$items" | grep -c .); done_n=$(printf '%s\n' "$items" | grep -cE '\[[xX]\]')
    next=$(printf '%s\n' "$items" | grep -m1 -E '\[ \]' | sed -E 's/^- \[ \][[:space:]]*//')
    [ "$total" -gt 0 ] && echo "plan 진행: $done_n/$total 항목 체크됨.${next:+ 체크되지 않은 첫 항목: ${next:0:300}}"
  fi
  # 단위 표는 intent의 '## 단위' 섹션에 있다. 예전 작업은 units/<기능>.md에 있다.
  tbl=""
  if [ -n "$un" ] && [ -f "$base/$un" ]; then tbl=$(tr -d '\r' < "$base/$un")
  elif [ -f "$base/$it" ]; then tbl=$(awk '{sub(/\r$/,"")} /^## 단위/{p=1;next} /^## /{p=0} p' "$base/$it"); fi
  if printf '%s\n' "$tbl" | grep -qE '^[[:space:]]*\|'; then
    # 표의 상태 칸(4번째)을 앞뒤 공백을 떼고 센다. 처음 두 줄은 머리글과 구분선이다. 칸 안의 \|는 구분자가 아니므로 먼저 지운다.
    # LC_ALL=C: macOS awk는 문자열 비교에 로캘 정렬을 써서 UTF-8 로캘에서 '완료'와 '진행'을 같다고 본다(CI macOS에서 확인)
    cnt=$(printf '%s\n' "$tbl" | grep -E '^[[:space:]]*\|' | LC_ALL=C awk -F'|' 'NR>2{gsub(/\\[|]/,""); gsub(/^[ \t]+|[ \t]+$/,"",$5); t++; if($5=="완료")d++} END{print d+0"/"t+0}')
    echo "단위 진행: $cnt 완료."
  fi
  echo "--- 최근 커밋 ---"; git -C "$root" log --oneline -5
  exit 0
fi

if [ "$src" = startup ]; then
  # 본 적 있는 모델 목록: ~/agent-harness/.state/seen-models (git에 넣지 않음). 모델을 오가며 써도 모델마다 한 번만 알린다.
  model=$(field .model); model=${model%%\[*}                                 # model은 빠질 수 있다(공식 문서). [1m] 같은 표시는 뗀다
  [ -n "$model" ] && [ -d "$HOME/agent-harness" ] || exit 0
  S="$HOME/agent-harness/.state"; seen="$S/seen-models"; mkdir -p "$S" || exit 0
  if [ ! -f "$seen" ]; then                                                  # 첫 실행: 예전 점검 기록(last-audit 둘째 줄부터 모델)이 있으면 이어받는다
    tail -n +2 "$S/last-audit" 2>/dev/null | tr -d '\r' | sed 's/\[.*//' | grep . > "$seen"
    rm -f "$S/last-audit" "$S/last-model" "$S/audit-notified"
    [ -s "$seen" ] || { echo "$model" > "$seen"; exit 0; }
  fi
  grep -qxF -- "$model" "$seen" && exit 0
  prev=$(tail -n1 "$seen"); echo "$model" >> "$seen" || exit 0
  m="처음 쓰는 모델이다($prev → $model). 예전 모델에 맞춘 지침이 남아 있을 수 있으니 /doctor prompt-audit 을 한 번 실행한다."
  # 터미널이 아닌 앱(Paseo, T3 Code 등)에서는 훅 알림이 화면에 보이지 않을 수 있어 에이전트에게도 넣는다. additionalContext는 사실 문장으로 쓴다(D7)
  case "${CLAUDE_CODE_ENTRYPOINT:-}" in
    ""|cli) jq -n --arg m "$m" '{systemMessage: $m}' ;;
    *) jq -n --arg m "$m" --arg c "$m 이 앱에서는 훅 알림이 화면에 보이지 않을 수 있어, 첫 답 끝에 이 내용을 한 줄로 전하면 사용자가 알 수 있다." \
         '{systemMessage: $m, hookSpecificOutput: {hookEventName: "SessionStart", additionalContext: $c}}' ;;
  esac
fi
exit 0
