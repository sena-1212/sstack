#!/usr/bin/env bash
# 실행 위치: run-skill-eval.sh가 만든 임시 git 저장소(main 브랜치, 첫 커밋 있음)
# PR 하나에 들어가지 않는 기능의 intent와 units 목록이 이미 승인된 상황: 초안을 작업 트리에 두고(커밋하지 않음) 단위 spec 단계부터 시작한다.
set -euo pipefail
: > .sstack && git add .sstack && git commit -qm "sstack 적용(--project)"   # 작업 문서 폴더가 repo 루트인 repo
mkdir -p src/auth src/mail src/admin
echo 'export function signup(email) { return { email }; }' > src/auth/signup.js
echo 'export function login(email) { return true; }' > src/auth/login.js
echo 'export function send(to, body) {}' > src/mail/send.js
echo 'export function listUsers() { return []; }' > src/admin/users.js
git add . && git commit -qm "회원가입·로그인·메일·관리자"
git checkout -qb worktree-account-security
mkdir -p intent units
cat > intent/account-security.md <<'INTENT'
## 문제
가입 이메일을 확인하지 않고, 비밀번호를 잊으면 복구할 방법이 없고, 관리자가 계정을 잠글 수 없다.

## 원하는 결과
- 가입 직후 인증 메일을 보내고, 인증한 계정만 로그인할 수 있다.
- 비밀번호를 잊은 사용자가 메일 링크로 비밀번호를 다시 정할 수 있다.
- 관리자가 계정을 잠그고 풀 수 있고, 잠긴 계정은 로그인할 수 없다.

## 영향받는 사용자·시스템
- 신규 가입자, 기존 사용자, 관리자
- `src/auth/`, `src/mail/`, `src/admin/`

## 제약
- 각 기능은 따로 리뷰·배포할 수 있어야 한다.

## 미해결 질문
- 없음
INTENT
cat > units/account-security.md <<'UNITS'
| 단위 | 범위 | 의존 | 상태 |
|---|---|---|---|
| account-security-1-email-verify | 가입 직후 인증 메일을 보내고, 인증한 계정만 로그인할 수 있다 | - | 대기 |
| account-security-2-password-reset | 메일 링크로 비밀번호를 다시 정할 수 있다 | - | 대기 |
| account-security-3-account-lock | 관리자가 계정을 잠그고 풀 수 있다 | - | 대기 |
UNITS
