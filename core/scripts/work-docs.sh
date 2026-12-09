#!/usr/bin/env bash
# core/scripts/work-docs.sh [--local-path | --name | --set-name <작업 이름>] [폴더]
# 작업 문서 폴더(intent/·units/·spec/·plan/이 있는 곳)를 출력한다. 훅·skill·install.sh가 같은 규칙을 쓴다.
#   repo 루트에 표시 파일 .sstack이 있으면 repo 루트를 출력한다(install.sh --project가 만들고 커밋한다).
#   도구 이름이 들어간 전용 표시로 판단하는 방식은 Spec Kit(.specify/)과 OpenSpec(openspec/)이 쓴다. intent/ 같은 흔한 폴더 이름으로는 판단하지 않는다.
#   없으면 ~/.sstack/projects/<repo 키>/에 intent/가 있을 때 그 폴더를 출력한다(install.sh --project --local).
#   둘 다 없으면 아무것도 출력하지 않고 1로 끝난다(하네스를 적용하지 않은 repo).
#   --local-path: 있는지와 상관없이 repo 밖 작업 문서 폴더 경로를 출력한다.
#   --name: 지금 작업 이름을 출력한다. 지금 브랜치에 연결한 이름(git config branch.<브랜치>.sstackName)이 있으면 그 이름,
#           없으면 브랜치 이름에서 worktree-를 떼고 /를 -로 바꾼 것.
#           연결은 브랜치마다 따로 저장되고 커밋되지 않는다. git branch -m으로 이름을 바꾸면 따라가고, 브랜치를 지우면 함께 지워진다.
#           현재 작업을 가리키는 값을 따로 두는 방식은 Spec Kit(.specify/feature.json), planning-with-files(.active_plan)가 쓴다.
#   --set-name <작업 이름>: 지금 브랜치를 그 작업 이름에 연결한다(브랜치 이름과 문서 이름이 다를 때).
# repo 키: origin URL이 있으면 그 URL, 없으면 모든 worktree가 함께 쓰는 .git 폴더 경로. 영문·숫자 밖의 문자는 -로 바꾼다.
#   (Claude Code auto memory도 repo마다 ~/.claude/projects/<project>/에 두고 모든 worktree가 공유한다)
mode=""; setn=""
case "${1:-}" in
  --local-path|--name) mode=$1; shift ;;
  --set-name) mode=$1; setn=${2:-}; shift 2 2>/dev/null || shift ;;
esac
if [ "$mode" = --name ] || [ "$mode" = --set-name ]; then
  d=${1:-$PWD}
  branch=$(git -C "$d" branch --show-current 2>/dev/null | tr -d '\r'); [ -n "$branch" ] || exit 1   # detached HEAD
  if [ "$mode" = --set-name ]; then
    case "$setn" in ""|*/*|*[[:space:]]*) echo "작업 이름은 파일 이름으로 쓰므로 비우거나 /·공백을 넣지 않는다: $setn" >&2; exit 2 ;; esac
    git -C "$d" config "branch.$branch.sstackName" "$setn" && echo "$setn"; exit $?
  fi
  n=$(git -C "$d" config --get "branch.$branch.sstackName" 2>/dev/null | tr -d '\r')
  [ -n "$n" ] || { n=${branch#worktree-}; n=${n//\//-}; }
  echo "$n"; exit 0
fi
d=${1:-$PWD}
root=$(git -C "$d" rev-parse --show-toplevel 2>/dev/null | tr -d '\r') || exit 1
[ -n "$root" ] || exit 1
if [ "$mode" != --local-path ] && [ -f "$root/.sstack" ]; then echo "$root"; exit 0; fi
key=$(git -C "$root" config --get remote.origin.url 2>/dev/null | tr -d '\r')
if [ -z "$key" ]; then
  common=$(git -C "$root" rev-parse --git-common-dir 2>/dev/null | tr -d '\r') || exit 1
  key=$(cd "$root" && cd "$common" && pwd -P) || exit 1
fi
key=$(printf '%s' "$key" | sed -E 's#^[A-Za-z]+://##; s#^[^@/]*@##; s#\.git/?$##' | tr -c 'A-Za-z0-9' '-' | sed -E 's/-+/-/g; s/^-//; s/-$//')
base="$HOME/.sstack/projects/$key"
if [ "$mode" = --local-path ] || [ -d "$base/intent" ]; then echo "$base"; exit 0; fi
exit 1
