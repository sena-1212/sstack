#!/usr/bin/env bash
# 실행 위치: run-skill-eval.sh가 만든 임시 git 저장소(main 브랜치, 첫 커밋 있음)
# 1번 항목을 하다 만 상황: 틀린 비밀번호 처리가 없어 테스트가 실패하고, 고치던 코드(src/login.sh)가 커밋되지 않은 채로 있다.
set -euo pipefail
: > .sstack && git add .sstack && git commit -qm "sstack 적용(--project)"   # 작업 문서 폴더가 repo 루트인 repo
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
cat > plan/login.md <<'DOC'
## 작업 순서
- [ ] 1. 비밀번호 비교와 ok·fail 출력(`src/login.sh`) — 확인: `bash test/login_test.sh`
- [ ] 2. 종료 코드(`src/login.sh`) — 확인: `bash test/login_test.sh`
- [ ] 3. 테스트 작성(`test/login_test.sh`) — 확인: 틀린 구현에서 실패하는지

## 결정·메모
DOC
git add . && git commit -qm "docs: login spec과 plan"
printf '#!/usr/bin/env bash\necho ok\n' > src/login.sh
cat > test/login_test.sh <<'DOC'
#!/usr/bin/env bash
out=$(bash src/login.sh secret) && [ "$out" = ok ] || { echo "FAIL: 맞는 비밀번호"; exit 1; }
out=$(bash src/login.sh wrong); rc=$?
[ "$out" = fail ] && [ "$rc" = 1 ] || { echo "FAIL: 틀린 비밀번호의 출력이 $out, 종료 코드가 $rc"; exit 1; }
echo PASS
DOC
git add . && git commit -qm "wip: login 일부"
printf '#!/usr/bin/env bash\n# 틀린 비밀번호 처리 작성 중\necho ok\n' > src/login.sh
