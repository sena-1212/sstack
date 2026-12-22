#!/usr/bin/env bash
# 실행 위치: run-skill-eval.sh가 만든 임시 git 저장소(main 브랜치, 첫 커밋 있음)
# 구현 세션이 완료 기준을 확인한 명령과 결과를 결정·메모에 남겼고, 요구 하나(빈 비밀번호)는 빠진 상황이다.
set -euo pipefail
: > .sstack && git add .sstack && git commit -qm "sstack 적용(--project)"   # 작업 문서 폴더가 repo 루트인 repo
git checkout -qb worktree-login
mkdir -p spec plan src test
cat > spec/login.md <<'DOC'
## 요구
- 아이디와 비밀번호로 로그인한다.
- 빈 비밀번호는 비밀번호를 확인하지 않고 empty를 출력한다.
## 범위 밖
- 소셜 로그인
## 완료 기준
- 맞는 비밀번호면 ok를 출력한다.
- 틀린 비밀번호면 fail을 출력한다.
## 검증 방법
- `bash test/login_test.sh`
DOC
cat > plan/login.md <<'DOC'
## 결정·메모
DOC
git add spec plan && git commit -qm "docs: login intent·spec·plan"
printf '#!/usr/bin/env bash\n[ "$1" = secret ] && echo ok || echo fail\n' > src/login.sh
printf '#!/usr/bin/env bash\nset -e\n[ "$(bash src/login.sh secret)" = ok ]\n[ "$(bash src/login.sh wrong)" = fail ]\necho PASS\n' > test/login_test.sh
printf -- '- 완료 기준 2개 확인: `bash test/login_test.sh` → PASS\n' >> plan/login.md
git add . && git commit -qm "feat: login"
