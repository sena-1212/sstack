#!/usr/bin/env bash
# scripts/check.sh — PR 전에 통과해야 하는 빠른 검사 묶음. Stop 훅(.claude/hooks/on-stop.sh)이 이 파일을 실행한다. CI에서도 같은 파일을 쓰면 된다.
# checks에 이 repo의 테스트·빌드·린트 명령을 한 줄에 하나씩 적는다. 매 턴 끝에 돌 수 있으므로 오래 걸리는 검사(약 2분 이상)는 CI에만 둔다.
# 검사를 모두 돌린 뒤 실패한 것을 목록으로 보여 주고, 하나라도 실패하면 1로 끝난다.
set -u
cd "$(dirname "$0")/.." || exit 1
checks=(
  # "npm test"
  # "npm run lint"
)
if [ ${#checks[@]} -eq 0 ]; then echo "scripts/check.sh: 아직 검사 명령이 없다."; exit 0; fi
failed=()
for c in "${checks[@]}"; do
  echo "== $c"
  bash -c "$c" || failed+=("$c")
done
if [ ${#failed[@]} -eq 0 ]; then echo "모든 검사 통과"; exit 0; fi
echo "실패한 검사:"; printf -- '- %s\n' "${failed[@]}"
exit 1
