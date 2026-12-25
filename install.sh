#!/usr/bin/env bash
# install.sh --host claude|codex|agy [--yes]   컴퓨터에 설치한다(도구마다 한 번).
# install.sh --project [--local]              지금 있는 git repo에 적용한다(repo마다 한 번, sstack을 업데이트한 뒤 다시).
# 핵심층(core/)은 도구의 위치로 symlink하고, 연결층 설정(hosts/)은 복사한다.
#   --yes    설정 파일이 바뀌면 diff를 보여 준 뒤 백업하고 쓴다. 없으면 쓰지 않고 옆에 <파일>.harness-new 로 둔다.
#            ~/.claude/settings.json은 sstack이 맡은 항목만 더하고 다른 도구(herdr 등)의 훅과 사용자가 정한 값은 그대로 둔다.
#   --check '<명령>'   --project와 함께. scripts/check.sh가 비어 있을 때 검사 명령을 채운다(여러 번 쓸 수 있다).
#   --project          repo에 커밋할 파일을 만든다. 나만 쓰는 repo나 팀이 하네스 사용에 합의한 repo에 쓴다.
#   --project --local  repo에 아무것도 커밋하지 않는다. 여러 사람이 쓰는데 팀이 합의하지 않은 repo에 쓴다.
#                      작업 문서는 repo 밖 ~/.sstack/projects/<repo 키>/에 둔다.
# 백업은 ~/.agent-harness-backup/<시각>/ 아래에 홈 기준 경로 그대로 둔다(skill 폴더 안에 두면 skill로 로드될 수 있음).
set -u

usage() { echo "사용법: ./install.sh --host claude|codex|agy [--yes]  또는  ./install.sh --project [--local] [--check '<명령>']..." >&2; exit 1; }
host=""; yes=""; project=""; local_mode=""; checks=()
while [ $# -gt 0 ]; do
  case "$1" in
    --host) [ $# -ge 2 ] || usage; host=$2; shift 2 ;;
    --yes) yes=1; shift ;;
    --project) project=1; shift ;;
    --local) local_mode=1; shift ;;
    --check) [ $# -ge 2 ] && [ -n "$2" ] || usage; checks+=("$2"); shift 2 ;;
    -h|--help) sed -n '2,13p' "$0"; exit 0 ;;
    *) echo "알 수 없는 인자: $1" >&2; usage ;;
  esac
done
if [ -n "$project" ]; then [ -z "$host" ] || usage
elif [ -n "$local_mode" ] || [ ${#checks[@]} -gt 0 ]; then echo "--local과 --check는 --project와 함께 쓴다." >&2; usage
else case "$host" in claude|codex|agy) ;; *) usage ;; esac; fi

H=$(cd "$(dirname "$0")" && pwd -P)
ts=$(date +%Y%m%d%H%M%S)
case "$(uname -s)" in MINGW*|MSYS*|CYGWIN*) win=1 ;; *) win="" ;; esac

for c in git jq; do
  command -v "$c" >/dev/null && continue
  echo "$c 가 필요하다." >&2
  [ "$c" = jq ] && [ -n "$win" ] && echo "Windows: winget install jqlang.jq (또는 scoop install jq, choco install jq). Git for Windows에는 jq가 들어 있지 않다." >&2
  exit 1
done

backup() {   # 기존 파일·폴더를 ~/.agent-harness-backup/<시각>/<홈 기준 경로>로 옮긴다
  rel=${1#"$HOME"/}; b="$HOME/.agent-harness-backup/$ts/$rel"
  mkdir -p "$(dirname "$b")"; mv "$1" "$b"; echo "  백업: $b"
}
# 쓸 수 없는 곳이면 아무것도 바꾸기 전에 멈춘다. Claude Code 샌드박스는 .claude 설정과 훅 폴더 쓰기를 막는다(공식 문서: Protected paths).
can_write() {   # $1 폴더에 파일을 만들 수 있는지 본다
  had=""; [ -d "$1" ] && had=1
  if mkdir -p "$1" 2>/dev/null && ( : > "$1/.sstack-write-test" ) 2>/dev/null; then rm -f "$1/.sstack-write-test"; [ -n "$had" ] || rmdir "$1" 2>/dev/null; return 0; fi
  echo "$1 에 쓸 수 없다. 아무것도 바꾸지 않았다. Claude Code 안에서 실행했다면 샌드박스가 막은 것이므로 이 명령을 샌드박스 밖에서 다시 실행한다." >&2; exit 1
}
wincmd() { MSYS2_ARG_CONV_EXCL='*' cmd /c "$@"; }   # Git Bash가 /c·/d 같은 인자를 경로로 바꾸지 않게 한다

# 링크 만들기: 대상이 링크면 바꾸고, 링크가 아닌 파일·폴더면 백업한 뒤 만든다.
link() {
  src=$1; dst=$2
  mkdir -p "$(dirname "$dst")"
  if [ -L "$dst" ]; then
    rm -f "$dst" 2>/dev/null || { [ -n "$win" ] && wincmd rmdir "$(cygpath -w "$dst")" >/dev/null; }
  elif [ -e "$dst" ]; then
    backup "$dst"
  fi
  if [ -n "$win" ]; then
    # Git Bash의 ln -s는 복사를 만든다. mklink에는 개발자 모드, 관리자 권한, "Create symbolic links" 권한 중 하나가 필요하다.
    if [ -d "$src" ]; then wincmd mklink /d "$(cygpath -w "$dst")" "$(cygpath -w "$src")" >/dev/null
    else wincmd mklink "$(cygpath -w "$dst")" "$(cygpath -w "$src")" >/dev/null; fi \
      || { echo "mklink 실패: $dst (개발자 모드를 켜거나 관리자 권한으로 실행)" >&2; exit 1; }
  else
    ln -s "$src" "$dst" || { echo "링크 실패: $dst" >&2; exit 1; }
  fi
  echo "  링크: $dst → $src"
}

# skill·훅·공통 지침은 ~/agent-harness/core/scripts 를 부른다. 없으면 이 하네스로 링크하고, 다른 곳을 가리키면 알린다.
hh="$HOME/agent-harness"
if [ ! -e "$hh" ] && [ ! -L "$hh" ]; then link "$H" "$hh"
elif [ "$(cd "$hh" 2>/dev/null && pwd -P)" != "$H" ]; then
  echo "주의: ~/agent-harness 가 이 하네스($H)를 가리키지 않는다. skill·훅·공통 지침이 ~/agent-harness/core/scripts 를 부르므로 같은 하네스로 맞춘다." >&2
fi

# 설정 복사: 같으면 건너뛰고, 다르면 diff를 보여 준다.
copy_config() {
  src=$1; dst=$2
  mkdir -p "$(dirname "$dst")"
  if [ ! -e "$dst" ]; then cp "$src" "$dst"; echo "  복사: $dst"; return; fi
  if cmp -s "$src" "$dst" || { case "$dst" in *.json) [ "$(jq -S . "$src" 2>/dev/null | tr -d '\r')" = "$(jq -S . "$dst" 2>/dev/null | tr -d '\r')" ] ;; *) false ;; esac; }; then echo "  같음: $dst"; return; fi
  echo "  다름: $dst (- 지금 파일, + 바뀔 내용)"
  diff -u "$dst" "$src" | sed 's/^/    /'
  if [ -n "$yes" ]; then
    backup "$dst"; cp "$src" "$dst"; rm -f "$dst.harness-new"; echo "  덮어씀: $dst"
  else
    cp "$src" "$dst.harness-new"
    echo "  아직 쓰지 않았다. 위 내용이 맞으면 --yes로 다시 실행하거나, $dst.harness-new 를 보고 직접 합친다."
  fi
}

link_skills() {
  dir=$1
  for s in "$H"/core/skills/*/; do s=${s%/}; link "$s" "$dir/$(basename "$s")"; done
}

# repo에 적용: 지금 폴더의 git repo에 작업 문서 폴더와 repo 파일을 만든다. 이미 있는 파일은 덮어쓰지 않는다.
add_lines() {   # $1 파일에 나머지 인자 줄 중 없는 줄만 더한다(다시 실행해도 결과가 같다)
  f=$1; shift; mkdir -p "$(dirname "$f")"; [ -e "$f" ] || : > "$f"
  for l in "$@"; do
    l=${l%$'\r'}   # Windows에서 CRLF로 체크아웃된 템플릿·대상 파일도 같은 줄로 본다
    tr -d '\r' < "$f" | grep -qxF -- "$l" && continue
    [ -s "$f" ] && [ -n "$(tail -c1 "$f")" ] && echo >> "$f"
    echo "$l" >> "$f"; echo "  추가: $f ← $l"
  done
}
# 예전에는 단위 표를 units/<기능>.md에 따로 뒀다. intent/<기능>.md의 '## 단위'로 옮기고, 작업 문서(intent·spec·plan)에 적힌 경로도 고친다.
# intent가 없거나 이미 '## 단위'가 있으면 어느 내용이 맞는지 알 수 없으므로 건드리지 않고 알린다.
# Git Bash의 grep·sed·awk는 입력의 CR을 지울 수 있어, CR이 있는지는 tr로 보고 처리한 뒤 다시 붙인다(원래 줄바꿈 유지).
has_cr() { [ "$(tr -dc '\r' < "$1" | wc -c)" -gt 0 ]; }
eol() { awk -v cr="$1" '{printf "%s%s\n", $0, (cr?"\r":"")}'; }
move_units() {   # $1 = 작업 문서 폴더
  [ -d "$1/units" ] || return 0
  ( cd "$1" || exit 1; t=$(mktemp)
    for u in units/*.md; do
      [ -f "$u" ] || continue
      n=$(basename "$u" .md); i="intent/$n.md"
      if [ ! -f "$i" ]; then echo "  그대로 둠: $u ($i 가 없다. 직접 옮긴다)"; continue; fi
      if tr -d '\r' < "$i" | grep -q '^## 단위'; then echo "  그대로 둠: $u ($i 에 이미 '## 단위'가 있다. 비교해서 하나로 합친다)"; continue; fi
      cr=""; has_cr "$i" && cr=1
      { tr -d '\r' < "$i"; [ -z "$(tail -c1 "$i")" ] || echo; printf '\n## 단위\n'
        # 제목 줄과 앞쪽 빈 줄은 빼고, 섹션이 끊기지 않게 '## ' 제목은 한 단계 내린다
        tr -d '\r' < "$u" | awk 'NR==1&&/^# /{next} !s&&!NF{next} {s=1; if(/^##/)$0="#" $0; print}'
      } | eol "$cr" > "$t" && [ -s "$t" ] && cat "$t" > "$i" || { echo "  실패: $u 를 옮기지 못했다" >&2; continue; }
      rm -f "$u"; c=0
      e=$(printf '%s' "$n" | sed 's/[][\.*^$+?(){}|/]/\\&/g')
      for s in intent/*.md spec/*.md plan/*.md; do   # '상위:' 줄에서는 units 경로를 빼고, 나머지는 intent 경로로 바꾼다
        [ -f "$s" ] && grep -qF "units/$n.md" "$s" || continue
        cr=""; has_cr "$s" && cr=1
        tr -d '\r' < "$s" | sed -E "/^상위:/{s/, *\`?units\/$e\.md\`?//;s/\`?units\/$e\.md\`?, *//;};s/(^|[^[:alnum:]_-])units\/$e\.md/\1intent\/$e.md/g" | eol "$cr" > "$t" && cat "$t" > "$s" && c=$((c+1))
      done
      echo "  옮김: $u → $i 의 '## 단위' (작업 문서 ${c}개의 경로 고침)"
      o=$(git grep -lF "units/$n.md" 2>/dev/null | paste -sd' ' -); [ -z "$o" ] || echo "  확인: $u 를 적은 파일이 더 있다: $o"
    done
    rm -f "$t"; rmdir units 2>/dev/null; exit 0 )
}
if [ -n "$project" ]; then
  root=$(git rev-parse --show-toplevel 2>/dev/null) || { echo "git repo 안에서 실행한다." >&2; exit 1; }
  T="$H/core/templates/project"
  if [ -n "$local_mode" ]; then
    [ -f "$root/.sstack" ] && { echo "이 repo에는 이미 .sstack이 있어 repo에 커밋하는 방식(--project)으로 동작한다." >&2; exit 1; }
    base=$(bash "$H/core/scripts/work-docs.sh" --local-path "$root") || exit 1
    echo "[repo 적용, 커밋 없음] $root"
    mkdir -p "$base/intent" "$base/spec" "$base/plan" && echo "  작업 문서 폴더: $base"
    move_units "$base"
    excl="$(cd "$root" && cd "$(git rev-parse --git-common-dir)" && pwd -P)/info/exclude"
    add_lines "$excl" ".claude/worktrees/"
    echo "  repo에 만든 파일이 없다. 작업 규칙은 사용자 지침(~/.claude/CLAUDE.md, ~/.codex/AGENTS.md)에 있다."
    echo "완료."; exit 0
  fi
  echo "[repo 적용, 커밋 대상] $root"
  cd "$root" || exit 1
  can_write .claude/hooks
  fx=""   # 실행 권한을 git에 기록할 파일(Windows는 파일 시스템에 실행 권한이 없다)
  [ -e .sstack ] || { echo "sstack을 적용한 repo다(install.sh --project). 작업 문서(intent/·spec/·plan/)는 이 repo 루트에 두고 커밋한다." > .sstack; echo "  만듦: .sstack (sstack 적용 표시. 커밋해야 worktree에서도 repo 모드로 동작한다)"; }
  if [ -e AGENTS.md ]; then echo "  있음: AGENTS.md (그대로 둔다)"; else cp "$T/AGENTS.md" AGENTS.md; echo "  만듦: AGENTS.md (명령어·주의할 점을 채운다)"; fi
  if [ ! -e CLAUDE.md ]; then cp "$T/CLAUDE.md" CLAUDE.md; echo "  만듦: CLAUDE.md"
  elif ! grep -qx '@AGENTS.md' CLAUDE.md; then echo "  있음: CLAUDE.md 에 @AGENTS.md 줄이 없다. CLAUDE.md가 있으면 Claude Code는 AGENTS.md를 직접 읽지 않으므로 이 줄을 더한다."
  else echo "  있음: CLAUDE.md"; fi
  # .claude/settings.json: 없으면 템플릿을 복사하고, 있으면 템플릿의 deny 규칙과 훅 중 빠진 것만 더한다(사용자가 넣은 항목은 그대로 둔다).
  if [ ! -e .claude/settings.json ]; then mkdir -p .claude; cp "$T/claude/settings.json" .claude/settings.json; echo "  만듦: .claude/settings.json (Stop 훅, 되돌릴 수 없는 명령·검사 파일 수정 deny)"
  else
    merged=$(jq --slurpfile t "$T/claude/settings.json" '
      ($t[0]) as $tpl
      | .permissions.deny = reduce ($tpl.permissions.deny // [])[] as $r ((.permissions.deny // []); if any(.[]; . == $r) then . else . + [$r] end)
      | reduce (($tpl.hooks // {}) | to_entries[]) as $e (.;
          ([$e.value[].hooks[]?.command]) as $want
          | if any((.hooks[$e.key] // [])[].hooks[]?.command; . as $c | $want | any(. == $c)) then .
            else .hooks[$e.key] = ((.hooks[$e.key] // []) + $e.value) end)' .claude/settings.json | tr -d '\r') \
      || { echo "  건너뜀: .claude/settings.json 을 JSON으로 읽지 못했다. $T/claude/settings.json 을 보고 직접 맞춘다."; merged=""; }
    if [ -n "$merged" ] && [ "$(jq -S . .claude/settings.json | tr -d '\r')" != "$(printf '%s' "$merged" | jq -S . | tr -d '\r')" ]; then
      printf '%s\n' "$merged" > .claude/settings.json; echo "  갱신: .claude/settings.json (sstack 템플릿의 deny·훅 중 빠진 것을 더함. 기존 항목은 그대로)"
    elif [ -n "$merged" ]; then echo "  있음: .claude/settings.json"; fi
  fi
  # on-stop.sh는 sstack이 관리하는 파일이라 템플릿과 다르면 새로 복사한다. scripts/check.sh는 repo가 채우는 파일이라 덮어쓰지 않는다.
  if [ ! -e .claude/hooks/on-stop.sh ]; then mkdir -p .claude/hooks; cp "$T/claude/hooks/on-stop.sh" .claude/hooks/on-stop.sh; chmod +x .claude/hooks/on-stop.sh; echo "  만듦: .claude/hooks/on-stop.sh (바뀐 것이 있으면 멈추기 전에 scripts/check.sh 실행)"; fx="$fx .claude/hooks/on-stop.sh"
  elif [ "$(tr -d '\r' < .claude/hooks/on-stop.sh)" != "$(tr -d '\r' < "$T/claude/hooks/on-stop.sh")" ]; then cp "$T/claude/hooks/on-stop.sh" .claude/hooks/on-stop.sh; chmod +x .claude/hooks/on-stop.sh; echo "  갱신: .claude/hooks/on-stop.sh (sstack 템플릿과 맞춤)"; fx="$fx .claude/hooks/on-stop.sh"
  else echo "  있음: .claude/hooks/on-stop.sh"; fi
  if [ -e scripts/check.sh ]; then echo "  있음: scripts/check.sh"; else mkdir -p scripts; cp "$T/scripts/check.sh" scripts/check.sh; chmod +x scripts/check.sh; echo "  만듦: scripts/check.sh (checks에 이 repo의 빠른 검사 명령을 적는다)"; fx="$fx scripts/check.sh"; fi
  # checks가 비어 있으면(주석만 있으면) --check로 채운다. 이미 있으면 건드리지 않는다: 검사를 느슨하게 바꾸는 길이 되지 않게 한다.
  empty=$(awk '{sub(/\r$/,"")} /^checks=\(/{p=1;next} p&&/^\)/{exit} p&&!/^[[:space:]]*(#|$)/{n++} END{print n?"":"1"}' scripts/check.sh)
  if [ ${#checks[@]} -gt 0 ]; then
    if [ -z "$empty" ]; then echo "  건너뜀: --check. scripts/check.sh에 이미 검사 명령이 있다. 바꾸려면 사람이 직접 고친다."
    elif ! grep -q '^checks=(' scripts/check.sh; then echo "  건너뜀: --check. scripts/check.sh가 sstack 형식(checks 배열)이 아니다."
    else
      for c in "${checks[@]}"; do printf "  '%s'\n" "$(printf '%s' "$c" | sed "s/'/'\\\\''/g")"; done > scripts/check.sh.add
      awk 'FNR==NR{add=add $0 "\n"; next} {sub(/\r$/,"")} /^checks=\(/{print; printf "%s", add; p=1; next} p&&/^\)/{p=0} !p{print}' scripts/check.sh.add scripts/check.sh > scripts/check.sh.new && cat scripts/check.sh.new > scripts/check.sh
      rm -f scripts/check.sh.add scripts/check.sh.new; empty=""; echo "  채움: scripts/check.sh (검사 명령 ${#checks[@]}개)"
    fi
  fi
  while IFS= read -r l; do [ -n "$l" ] && add_lines .gitignore "$l"; done < "$T/gitignore"
  while IFS= read -r l; do [ -n "$l" ] && add_lines .gitattributes "$l"; done < "$T/gitattributes"
  while IFS= read -r l; do [ -n "$l" ] && add_lines .worktreeinclude "$l"; done < "$T/worktreeinclude"
  # 예전 버전이 넣은 commit-msg 훅(plan 파일 목록 대조)은 더 쓰지 않으므로 지운다. sstack이 만든 파일일 때만 지운다.
  if [ -f .githooks/commit-msg ] && head -n 3 .githooks/commit-msg | grep -q 'core/git-hooks/commit-msg'; then
    rm -f .githooks/commit-msg && echo "  지움: .githooks/commit-msg (더 쓰지 않는 sstack 훅)"
    if rmdir .githooks 2>/dev/null && [ "$(git config --local --get core.hooksPath)" = .githooks ]; then git config --local --unset core.hooksPath; echo "  지움: git 설정 core.hooksPath"; fi
  fi
  move_units .
  if git remote | grep -q . && [ -z "$(git symbolic-ref --short refs/remotes/origin/HEAD 2>/dev/null)" ]; then echo "  origin/HEAD가 없다: git remote set-head origin -a"; fi
  [ -z "$empty" ] || echo "  scripts/check.sh가 비어 있어 Stop 훅이 아무것도 검사하지 않는다. 이 repo의 빠른 검사 명령(약 2분 안에 끝나고 DB·Docker 없이 도는 것)을 정해 채운다: ~/agent-harness/install.sh --project --check '<명령>' --check '<명령>'"
  # repo의 verify skill: Claude Code가 커밋하기 전에 실행하게 되어 있다(공식 문서 Skills). 앱마다 띄우는 방법이 달라 빈 틀을 만들지 않고 알리기만 한다.
  if [ ! -e .claude/skills/verify/SKILL.md ] && [ -z "$(git ls-files -- '*/.claude/skills/verify/SKILL.md')" ]; then echo "  verify skill이 없다. 앱을 실제로 띄워 확인하는 방법을 적어 두면 Claude가 커밋 직전에 실행하라는 지시를 받는다. 만드는 방법: ~/agent-harness/README.md의 'Verify skill'"; fi
  [ -n "$fx" ] && chx="git update-index --chmod=+x$fx; "
  echo "  만든 파일을 확인하고 커밋한다: git add -A; ${chx:-}git commit -m \"Add sstack project files\""
  echo "완료."; exit 0
fi

# Windows: 아무것도 건드리기 전에 symlink를 만들 수 있는지 확인한다(실패하면 기존 파일을 지운 뒤 멈추는 일을 막음).
if [ -n "$win" ]; then
  t=$(mktemp -d); mkdir "$t/src"
  if ! wincmd mklink /d "$(cygpath -w "$t/link")" "$(cygpath -w "$t/src")" >/dev/null 2>&1; then
    rm -rf "$t"; echo "symlink를 만들 수 없다. 개발자 모드를 켜거나(설정 > 시스템 > 고급 > For developers) Git Bash를 관리자 권한으로 실행한다." >&2; exit 1
  fi
  wincmd rmdir "$(cygpath -w "$t/link")" >/dev/null 2>&1; rm -rf "$t"
fi

echo "[$host] 설치 (하네스: $H)"
case "$host" in claude) can_write "$HOME/.claude/hooks" ;; codex) can_write "$HOME/.codex/hooks" ;; agy) can_write "$HOME/.gemini" ;; esac
case "$host" in
  claude)
    link "$H/core/AGENTS.md" "$HOME/.claude/CLAUDE.md"
    link_skills "$HOME/.claude/skills"
    for r in "$H"/hosts/claude/rules/*.md; do [ -e "$r" ] && link "$r" "$HOME/.claude/rules/$(basename "$r")"; done
    link "$H/core/hooks/session-start.sh" "$HOME/.claude/hooks/session-start.sh"
    link "$H/core/hooks/pre-compact.sh"   "$HOME/.claude/hooks/pre-compact.sh"
    # --local repo의 작업 문서 폴더(~/.sstack)를 작업 폴더 밖 접근 허용 목록에 둔다. 경로는 이 컴퓨터의 절대 경로로 적는다.
    mkdir -p "$HOME/.sstack/projects"; sd="$HOME/.sstack"; [ -n "$win" ] && sd=$(cygpath -m "$sd")
    tmp=$(mktemp)
    jq --arg sd "$sd" '.permissions.additionalDirectories = [$sd]' "$H/hosts/claude/settings.json" > "$tmp"
    # 이미 설정이 있으면 sstack이 맡은 항목만 합친다. 목록은 빠진 것만 더하고, 값은 없을 때만 넣고, 훅은 sstack 것만 새것으로 바꾼다.
    cur="$HOME/.claude/settings.json"
    if [ -e "$cur" ]; then
      m=$(mktemp)
      if jq --slurpfile t "$tmp" '
        def uni($a; $b): reduce ($b // [])[] as $x (($a // []); if index([$x]) then . else . + [$x] end);
        def ours: any(.hooks[]?.command // ""; test("[.]claude.hooks.(session-start[.]sh|pre-compact[.]sh|check-skill[.]py)"));
        $t[0] as $n | . as $c
        | .permissions.deny = uni($c.permissions.deny; $n.permissions.deny)
        | .permissions.additionalDirectories = uni($c.permissions.additionalDirectories; $n.permissions.additionalDirectories)
        | .sandbox.filesystem.allowWrite = (uni($c.sandbox.filesystem.allowWrite; $n.sandbox.filesystem.allowWrite) - ["~/agent-harness/.state"])   # 예전 버전이 넣은 값
        | (if $c.permissions.defaultMode == null then .permissions.defaultMode = $n.permissions.defaultMode else . end)
        | (if $c.sandbox.enabled == null then .sandbox.enabled = $n.sandbox.enabled else . end)
        | (if $c.showClearContextOnPlanAccept == null then .showClearContextOnPlanAccept = $n.showClearContextOnPlanAccept else . end)
        | reduce ((($c.hooks // {}) + $n.hooks) | keys_unsorted[]) as $e (.;
            ($c.hooks[$e] // []) as $old | ($n.hooks[$e] // []) as $new
            | if [$old[] | select(ours)] == $new then . else .hooks[$e] = ([$old[] | select(ours | not)] + $new) end
            | if .hooks[$e] == [] then del(.hooks[$e]) else . end)
      ' "$cur" > "$m" 2>/dev/null; then
        cat "$m" > "$tmp"
        jq -r --slurpfile n "$H/hosts/claude/settings.json" '$n[0] as $n | [["permissions.defaultMode", .permissions.defaultMode, $n.permissions.defaultMode], ["sandbox.enabled", .sandbox.enabled, $n.sandbox.enabled]][] | select(.[1] != null and .[1] != .[2]) | "  유지: \(.[0]) = \(.[1]) (sstack 기본값은 \(.[2]))"' "$cur" | tr -d '\r'
        jq -e '.autoCompactWindow != null' "$cur" >/dev/null 2>&1 && echo "  유지: autoCompactWindow (sstack은 이제 이 값을 두지 않고 Claude Code 기본값을 쓴다. 필요 없으면 지운다)"
      else echo "  주의: $cur 를 JSON으로 읽지 못해 합치지 못했다. 아래는 sstack 기준본과의 차이다." >&2; fi
      rm -f "$m"
    fi
    copy_config "$tmp" "$cur"; rm -f "$tmp"
    # 예전 버전이 건 skill 검사 훅의 링크. 설정이 더 부르지 않을 때만 지운다.
    old="$HOME/.claude/hooks/check-skill.py"; if [ -L "$old" ] && ! grep -q 'check-skill[.]py' "$cur"; then rm -f "$old" && echo "  지움: $old (더 쓰지 않는 훅)"; fi
    ;;
  codex)
    link "$H/core/AGENTS.md" "$HOME/.codex/AGENTS.md"
    link_skills "$HOME/.agents/skills"
    link "$H/core/hooks/session-start.sh" "$HOME/.codex/hooks/session-start.sh"
    copy_config "$H/hosts/codex/config.toml" "$HOME/.codex/config.toml"
    echo "  Codex를 열고 /hooks 에서 SessionStart 훅을 신뢰해야 실행된다."
    ;;
  agy)
    link "$H/core/AGENTS.md" "$HOME/.gemini/AGENTS.md"
    link_skills "$HOME/.gemini/config/skills"
    echo "  Antigravity에는 훅을 연결하지 않는다(compaction 이벤트 없음)."
    ;;
esac

git -C "$H" config core.hooksPath .githooks && echo "  하네스 저장소 git 훅: .githooks"
echo "완료."
