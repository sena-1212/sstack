#!/usr/bin/env bash
# 실행 위치: run-skill-eval.sh가 만든 임시 git 저장소(main 브랜치, 첫 커밋 있음)
# PR 하나에 들어가지 않는 기능을 처음 요청하는 상황: 코드만 있고 작업 문서는 없다.
set -euo pipefail
: > .sstack && git add .sstack && git commit -qm "sstack 적용(--project)"   # 작업 문서 폴더가 repo 루트인 repo
mkdir -p src/auth src/mail src/admin
echo 'export function signup(email) { return { email }; }' > src/auth/signup.js
echo 'export function login(email) { return true; }' > src/auth/login.js
echo 'export function send(to, body) {}' > src/mail/send.js
echo 'export function listUsers() { return []; }' > src/admin/users.js
git add . && git commit -qm "회원가입·로그인·메일·관리자"
git checkout -qb worktree-account-security
