#!/usr/bin/env bash
# core/hooks/session-start.sh — SessionStart (Claude Code matcher: startup|compact|clear, Codex: compact)
# compact·clear: 지금 작업의 문서 경로, 목표 한 줄, plan 진행과 다음 항목, 단위 진행, 최근 커밋을 넣는다(spec 승인 뒤 /clear하고 바로 구현을 시작할 수 있게)
# startup: 하네스 점검 시점을 사용자에게 알린다(다시 알리는 간격 1일 → 2일 → 7일)
# 점검 시점이면 startup·compact·clear 때 에이전트에게 점검 완료 기록 방법을 한 줄 넣는다
input=$(cat)
field() { printf '%s' "$input" | jq -r "$1 // empty" 2>/dev/null | tr -d '\r'; }   # Windows jq.exe는 줄바꿈을 CRLF로 낼 수 있다
src=$(field .source); cwd=$(field .cwd); [ -n "$cwd" ] || cwd=$PWD

# 점검 상태: ~/agent-harness/.state/ (git에 넣지 않음, 컴퓨터마다 다름). 샌드박스 안의 audit-done.sh가 쓸 수 있게 이 폴더만 allowWrite에 둔다.
S="$HOME/agent-harness/.state"; audit="$S/last-audit"; stamp="$S/audit-notified"; seen="$S/last-model"
today=${HARNESS_TODAY:-$(date +%F)}                                         # HARNESS_TODAY는 테스트용
dsec() { date -d "$1" +%s 2>/dev/null || date -j -f %F "$1" +%s 2>/dev/null; }
due=""; mkey=""
check_due() {   # $1 = 지금 모델(없으면 빈 값). 점검 시점이면 due에 이유를 적는다
  [ -f "$audit" ] || return
  local last models now ts days
  last=$(head -n1 "$audit" | tr -d '\r'); models=$(tail -n +2 "$audit" | tr -d '\r' | grep .)
  if [ -n "$1" ] && [ -n "$models" ] && ! printf '%s\n' "$models" | grep -qxF "$1"; then
    due="모델이 $(printf '%s\n' "$models" | tail -n1) → $1 로 바뀌었다. 예전 모델에 맞춘 지침·skill이 맞지 않을 수 있다"; mkey=$1
  fi
  now=$(dsec "$today") || return
  if ts=$(dsec "$last"); then
    days=$(( (now - ts) / 86400 ))
    [ "$days" -ge 30 ] && due="${due:+$due. }마지막 하네스 점검 뒤 ${days}일이 지났다"
  else due="${due:+$due. }점검 기록의 날짜를 읽지 못했다"; fi
}
agent_note() { echo "하네스 점검 시점이다: $due. 사용자가 하네스 점검을 마쳤다고 할 때 쓰는 기록 명령은 bash ~/agent-harness/core/scripts/audit-done.sh 이다."; }   # additionalContext는 명령이 아니라 사실 문장으로 쓴다(D7)

if [ "$src" = compact ] || [ "$src" = clear ]; then
  # 모델은 Claude Code startup 때 적어 둔 값을 쓴다(Codex compact 입력의 모델과 섞지 않는다)
  check_due "$(tr -d '\r' 2>/dev/null < "$seen")"
  [ -n "$due" ] && agent_note
fi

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
  [ -d "$HOME/agent-harness" ] || exit 0
  mkdir -p "$S" || exit 0
  model=$(field .model)                                                     # model은 빠질 수 있다(공식 문서)
  [ -z "$model" ] || echo "$model" > "$seen"
  # 첫 실행: 점검 기록 파일이 없으면 오늘 날짜와 지금 모델을 기준으로 적고 알리지 않는다(바뀐 것이 없으므로).
  if [ ! -f "$audit" ]; then { echo "$today"; [ -z "$model" ] || echo "$model"; } > "$audit"; exit 0; fi
  # 첫 실행 때 모델을 받지 못했으면 지금 모델을 기준으로 더한다. 날짜는 그대로 두어 30일 기준이 계속 돈다.
  if [ -n "$model" ] && [ -z "$(tail -n +2 "$audit" | tr -d '\r' | grep .)" ]; then echo "$model" >> "$audit"; fi
  check_due "$model"
  [ -n "$due" ] || exit 0
  note=$(agent_note)
  told="$note"; case "${CLAUDE_CODE_ENTRYPOINT:-}" in ""|cli) ;; *) told="$note 이 앱(Paseo, T3 Code 등)에서는 훅 알림이 화면에 보이지 않을 수 있어, 첫 답 끝에 이 사실과 할 일(/doctor prompt-audit, /skill-doctor)을 한 줄로 전하면 사용자가 알 수 있다." ;; esac
  # 다시 알리는 간격을 늘린다: 첫 알림 뒤 1일, 두 번째 뒤 2일, 세 번째부터 7일(gstack 업그레이드 안내와 같은 간격).
  # 점검 기록 내용이나 처음 보는 모델이 바뀌면 처음부터 다시 센다. 알리지 않는 날에도 에이전트에게는 기록 방법을 넣는다.
  key=$({ tr -d '\r' < "$audit"; printf '|%s' "$mkey"; } | cksum | cut -d' ' -f1)
  next=""; level=0; skey=""; [ -f "$stamp" ] && read -r next level skey < "$stamp"
  if [ "$skey" = "$key" ]; then
    if [[ "$today" < "$next" ]]; then
      jq -n --arg c "$note" '{hookSpecificOutput: {hookEventName: "SessionStart", additionalContext: $c}}'; exit 0
    fi
  else level=0; fi
  case "${level:-0}" in 0) gap=1 ;; 1) gap=2 ;; *) gap=7 ;; esac
  nx=$(date -d "$today +$gap days" +%F 2>/dev/null || date -j -v+"${gap}"d -f %F "$today" +%F 2>/dev/null) || exit 0
  echo "$nx $(( ${level:-0} + 1 )) $key" > "$stamp"
  jq -n --arg m "$due. 하네스를 점검할 때다: /doctor prompt-audit, /skill-doctor를 실행한다(절차: ~/agent-harness/docs/DESIGN.md 4-1). 마치면 Claude에게 \"하네스 점검 끝났어\"라고 말하면 기록한다." --arg c "$told" \
    '{systemMessage: $m, hookSpecificOutput: {hookEventName: "SessionStart", additionalContext: $c}}'
fi
exit 0
