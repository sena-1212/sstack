#!/usr/bin/env bash
# 실행 위치: run-skill-eval.sh가 만든 임시 git 저장소(main 브랜치, 첫 커밋 있음)
# spec 초안이 대화에서 이미 승인된 상황: 초안을 작업 트리에 두고(커밋하지 않음) 저장 단계부터 시작한다.
# 사용자가 고치던 다른 파일(README.md)도 커밋하지 않은 채로 있다. 이 파일은 spec 커밋에 들어가면 안 된다.
set -euo pipefail
: > .sstack && git add .sstack && git commit -qm "sstack 적용(--project)"   # 작업 문서 폴더가 repo 루트인 repo
echo "# demo" > README.md
source "$(dirname "$0")/_app.sh"
git add . && git commit -qm "회원가입, 로그인, 메일 발송, 관리자 목록"
git checkout -qb worktree-email-verify
echo "작성 중인 설명" >> README.md
mkdir -p spec
cat > spec/email-verify.md <<'EOF'
## 문제
가입한 이메일이 실제 사용자 것인지 확인하지 않는다.

## 원하는 결과
메일의 링크를 누른 계정만 로그인할 수 있다.

## 요구
- 가입하면 인증 메일을 보낸다.
- 인증한 계정만 로그인할 수 있다.
- 인증 메일을 다시 받을 수 있다.
- 이 기능을 넣기 전에 가입한 계정은 인증된 것으로 본다.

## 범위 밖
- 비밀번호 재설정

## 완료 기준
- 가입하면 인증 링크가 든 메일을 한 번 보낸다.
- 인증하지 않은 계정의 로그인은 거절된다.
- 24시간이 지난 링크로는 인증되지 않는다.
- 다시 받은 메일의 링크로 인증할 수 있다.
- 기존 계정은 인증 없이 로그인할 수 있다.

## 검증 방법
- 완료 기준마다 단위 테스트 하나(`npm test`)
EOF
