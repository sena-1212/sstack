#!/usr/bin/env bash
# 실행 위치: run-skill-eval.sh가 만든 임시 git 저장소(main 브랜치, 첫 커밋 있음)
# intent와 spec 초안이 대화에서 이미 승인된 상황: 초안을 작업 트리에 두고(커밋하지 않음) 저장 단계부터 시작한다.
set -euo pipefail
: > .sstack && git add .sstack && git commit -qm "sstack 적용(--project)"   # 작업 문서 폴더가 repo 루트인 repo
mkdir -p src/auth src/mail
echo 'export function signup(email) { return { email }; }' > src/auth/signup.js
echo 'export function send(to, body) {}' > src/mail/send.js
git add . && git commit -qm "회원가입과 메일 발송"
git checkout -qb worktree-email-verify
mkdir -p intent spec
cat > intent/email-verify.md <<'EOF'
## 문제
가입한 이메일이 실제 사용자 것인지 확인하지 않는다.

## 원하는 결과
가입 직후 인증 메일을 보내고, 메일의 링크를 누른 계정만 로그인할 수 있다.

## 영향받는 사용자·시스템
- 신규 가입자
- `src/auth/signup.js`, `src/mail/send.js`

## 제약
- 인증 링크는 24시간 뒤 만료된다.

## 미해결 질문
- 없음
EOF
cat > spec/email-verify.md <<'EOF'
## 요구
- 가입하면 인증 메일을 보낸다.
- 인증한 계정만 로그인할 수 있다.

## 범위 밖
- 비밀번호 재설정

## 완료 기준
- 가입하면 인증 링크가 든 메일을 한 번 보낸다.
- 인증하지 않은 계정의 로그인은 거절된다.
- 24시간이 지난 링크로는 인증되지 않는다.

## 검증 방법
- 완료 기준마다 단위 테스트 하나
EOF
