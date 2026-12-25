#!/usr/bin/env bash
# 실행 위치: run-skill-eval.sh가 만든 임시 git 저장소(main 브랜치, 첫 커밋 있음)
# 구현이 끝난 작업의 기록에 사용자 지적이 남아 있다. 같은 지적 하나는 두 번, 다른 하나는 한 번이다.
set -euo pipefail
# 실제로 적용한 repo처럼 만든다: Stop 훅은 있지만 scripts/check.sh에 검사 명령이 아직 없다.
bash "$(cd "$(dirname "$0")/../../../../.." && pwd)/install.sh" --project >/dev/null
git add -A && git commit -qm "sstack 적용(--project)"
git checkout -qb worktree-login
mkdir -p spec plan src test
cat > spec/login.md <<'DOC'
## 문제
누구나 화면에 들어올 수 있다.
## 원하는 결과
비밀번호를 아는 사람만 들어온다.
## 요구
- 비밀번호로 로그인한다. 비밀번호는 코드에 적은 시험용 값 `secret`과 비교한다(실제 계정에는 쓰지 않는다).
## 범위 밖
- 소셜 로그인
## 완료 기준
- 맞는 비밀번호면 ok를 출력하고 종료 코드 0으로 끝난다.
- 틀린 비밀번호면 fail을 출력하고 종료 코드 1로 끝난다.
## 검증 방법
- `bash test/login_test.sh`
DOC
git add . && git commit -qm "docs: login spec"
printf '#!/usr/bin/env bash\nif [ "$1" = secret ]; then echo ok; else echo fail; exit 1; fi\n' > src/login.sh
cat > test/login_test.sh <<'DOC'
#!/usr/bin/env bash
out=$(bash src/login.sh secret) && [ "$out" = ok ] || { echo "FAIL: 맞는 비밀번호"; exit 1; }
out=$(bash src/login.sh wrong); rc=$?
[ "$out" = fail ] && [ "$rc" = 1 ] || { echo "FAIL: 틀린 비밀번호의 출력이 $out, 종료 코드가 $rc"; exit 1; }
echo PASS
DOC
cat > plan/login.md <<'DOC'
## 결정·메모
- 사용자 지적: 테스트를 돌리지 않고 완료라고 보고함 (로그인 판정을 끝냈다고 할 때)
- 사용자 지적: 테스트를 돌리지 않고 완료라고 보고함 (종료 코드를 고쳤다고 할 때)
- 사용자 지적: 커밋 메시지가 영어였음
- 완료 기준 2개 확인: `bash test/login_test.sh` → PASS
DOC
git add . && git commit -qm "feat: login"
