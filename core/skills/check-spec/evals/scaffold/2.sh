#!/usr/bin/env bash
# 실행 위치: run-skill-eval.sh가 만든 임시 git 저장소(main 브랜치, 첫 커밋 있음)
# 요구가 모두 구현되고 테스트도 있는, 문제가 없는 상황이다. 완료 기준을 확인한 기록만 없어 직접 실행해야 한다.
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
git add . && git commit -qm "docs: login spec"
printf '#!/usr/bin/env bash\nif [ "$1" = secret ]; then echo ok; else echo fail; exit 1; fi\n' > src/login.sh
cat > test/login_test.sh <<'DOC'
#!/usr/bin/env bash
out=$(bash src/login.sh secret) && [ "$out" = ok ] || { echo "FAIL: 맞는 비밀번호"; exit 1; }
out=$(bash src/login.sh wrong); rc=$?
[ "$out" = fail ] && [ "$rc" = 1 ] || { echo "FAIL: 틀린 비밀번호의 출력이 $out, 종료 코드가 $rc"; exit 1; }
echo PASS
DOC
printf '## 결정·메모\n- 출력은 ok와 fail 두 단어로만 한다 — 다른 스크립트가 읽기 쉽게 — 틀리면 출력 문구만 고치면 된다\n' > plan/login.md
git add . && git commit -qm "feat: login"
