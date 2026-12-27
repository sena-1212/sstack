# sstack 구성안 (Claude Code 메인, Codex·Antigravity CLI 보조)

sstack의 규칙마다 무엇을 하는지와 근거를 적는다. 괄호 안 코드는 `docs/SOURCES.md`의 출처이고, "사용자 결정"은 근거 자료가 아니라 사용자가 정한 것이다. 설치와 사용법은 README, 동작의 세부는 각 스크립트에 있다.

- **적용 범위:** 로컬 컴퓨터의 CLI와, 로컬 Claude Code를 띄우는 앱(herdr, Paseo, T3 Code; 사용자 결정 2026-12-22). 메인은 Claude Code(구독, 1M 컨텍스트 모델), 보조는 Codex CLI와 Antigravity CLI(`agy`). 클라우드 세션은 범위 밖이다.
- **도구 중립:** 핵심층(지침, skill, 작업 문서, git 훅, 훅 로직)은 도구에 묶지 않고, 도구마다 다른 부분(설정, 훅 등록, 권한)만 연결층에 둔다.
- **역할:** 사람은 spec(여러 PR로 나눈 기능이면 intent도)을 승인하고 PR을 merge한다. plan은 되돌리기 어려운 작업에서만 승인한다. 구현과 검증은 에이전트가 한다.
- **규칙의 세기:** 규칙을 출처보다 강하게 두지 않는다. 근거가 없으면 "근거 없음"이라고 적는다. 모델이 이미 잘하는 일은 근거가 있을 때 하네스에서 뺀다.

## 1. 공통 방향

| 방향 | 공식 문서·블로그 | 논문 | 발표 | 공개 저장소·커뮤니티 |
|---|---|---|---|---|
| 항상 읽히는 지침은 짧게, 코드에 없는 것만 | D1, D2 | B1, P1, P4, L1 | T1, T2, T3, T7 | R1~R5, R8 |
| 꼭 지켜야 하는 규칙은 훅·deny·샌드박스로 강제하고, 그 수는 적게 | D1, D3, A5 | P1, P5, L2 | T1, T2 | R8, R9 |
| 모델이 이미 잘하는 일은 하네스로 강제하지 않는다 | D1 | B3, B11, P4 | T3, E3 | K1 |
| 의도·spec·plan은 대화가 아니라 파일에 두고 기준으로 삼는다 | D1, A6, S1 | P2, P6, P7, B4, B5 | T1, T7 | R3, R5, R6, R12 |
| 완료 기준을 적고, 자기 보고와 별개로 검증 | D1, A1, A2 | P8, B6, B7 | T1, T2, T5, T7 | R1~R4, C1 |
| 지침·skill은 낡고 쌓이니 주기적으로 정리 | D2, D3, A1 | L4, L5, B8, P4, E1 | T3, T4, T6 | R9, R10 |
| 승인 클릭 대신 auto 모드, 그 아래에 deny와 샌드박스 | D1, D10, A5, O1, O2 | P10, P11, L3, B9 | T1 | C2 |
| 핵심은 도구 중립, 설치·훅만 도구별로 | D3, O5, O7, AG | - | - | R1, R2, R4, R5, R10, R12, R13 |
| 개인 설정과 repo 설정을 나눈다 | D2, D4, D5 | - | T1 | R1, R2, R7 |

## 2. 구조

```text
sstack 저장소 (GitHub public, 로컬 clone을 ~/agent-harness로 링크)
├─ core/                     도구 중립 핵심층
│  ├─ AGENTS.md              ⇢ ~/.claude/CLAUDE.md, ~/.codex/AGENTS.md, ~/.gemini/AGENTS.md
│  ├─ skills/<이름>/          ⇢ ~/.claude/skills/, ~/.agents/skills/, ~/.gemini/config/skills/
│  │                           (SKILL.md, 수동 skill의 agents/openai.yaml, evals/)
│  ├─ hooks/                 ⇢ ~/.claude/hooks/ (session-start.sh, pre-compact.sh)
│  │                           session-start.sh ⇢ ~/.codex/hooks/
│  ├─ scripts/               work-docs.sh, check-skill.py, run-skill-eval.sh
│  └─ templates/project/     install.sh --project가 repo에 만드는 원본
├─ hosts/                    도구별 연결층: claude/settings.json → ~/.claude/, claude/rules/ ⇢ ~/.claude/rules/,
│                             codex/config.toml → ~/.codex/
├─ install.sh                --host claude|codex|agy (컴퓨터 설치) / --project [--local] (repo 적용)
├─ tests/smoke.sh            install.sh·훅·git 훅 스모크 테스트 (CI: os-smoke.yml)
├─ .githooks/pre-commit      커밋되는 SKILL.md 검사
├─ .github/workflows/        os-smoke.yml
├─ HARNESS_CHANGELOG.md      0.1.0 이후 수정 기록
└─ .state/                   (git 제외) 본 적 있는 모델 목록

repo 적용 --project: AGENTS.md, CLAUDE.md(@AGENTS.md), .claude/settings.json, .claude/hooks/on-stop.sh,
  scripts/check.sh, .gitattributes, .gitignore, .worktreeinclude, .sstack(적용 표시) (커밋. 작업 문서 폴더는 이후 spec이 만든다)
repo 적용 --project --local: repo에는 .git/info/exclude만, 작업 문서는 ~/.sstack/projects/<repo 키>/ (커밋 없음)
⇢ symlink   → 복사
```

- **작업 이름:** `work-docs.sh --name`이 정한다. 브랜치에 연결한 이름(`git config branch.<브랜치>.sstackName`)이 있으면 그 이름, 없으면 브랜치 이름에서 `worktree-`를 떼고 `/`를 `-`로 바꾼 것. 다르게 쓰려면 `--set-name`으로 연결한다. 공개 저장소는 현재 작업을 한 줄 파일로 가리키거나(R5, R19, R21, R23) 단위 이름으로 브랜치를 만든다(R19, R20, R22). 그래서 `spec`은 작업 이름으로 브랜치를 만들자고 제안한다(사용자 결정 2026-12-08). 연결을 브랜치마다 저장해 여러 세션이 포인터 하나를 함께 쓰는 문제(R5)를 피한다. git 2.22 이상.
- **끝난 작업 문서:** 옮기지 않는다. 같은 이름을 다시 쓰면 `spec`이 알린다(사용자 결정 2026-12-02. `archive/` 이동은 출처가 R6 하나).
- **설치:** 고정 위치 clone + `install.sh --host`(gstack과 같은 방식, R10; R1, R2, R4, R13). 핵심층은 symlink, 설정은 복사한다. symlink라 사용 중 고친 내용이 바로 sstack의 변경이 된다(D3, O5, D2). 설정은 Claude Code가 `/config`·`/model` 값을 직접 쓰므로 링크하지 않는다(D4). `~/.claude/settings.json`이 이미 있으면 sstack이 맡은 항목만 합친다: 목록은 빠진 것만 더하고, 값은 없을 때만 넣고, 훅은 sstack 것만 바꾼다. herdr가 같은 파일에 훅을 넣기 때문이다(R25). 쓰기 전에 `diff`를 보여 주고 `--yes`일 때만 쓴다. 기존 파일은 `~/.agent-harness-backup/`으로 옮긴다(D3). skill·훅이 `~/agent-harness/core/scripts`를 부르므로 이 링크가 없으면 설치 스크립트가 만든다(사용자 결정 2026-12-02, R10).
- **repo 적용:** 같은 스크립트가 컴퓨터 설치와 repo 적용을 나눈다(R9, R10). repo가 채우는 파일(AGENTS.md, CLAUDE.md, `scripts/check.sh`)은 덮어쓰지 않는다. sstack이 관리하는 부분은 다시 실행할 때마다 템플릿에 맞춘다: `.claude/settings.json`에는 템플릿의 deny와 훅 중 빠진 것만 더하고(사용자 항목은 그대로), `.claude/hooks/on-stop.sh`는 템플릿과 다르면 새로 복사한다. 예전 버전이 넣은 commit-msg 훅은 지운다(sstack이 만든 파일일 때만). sstack을 업데이트하면 repo마다 다시 실행하는 방식은 OpenSpec `openspec update`, Spec Kit의 프로젝트 파일 갱신과 같다(R6, R19; 사용자 결정 2026-12-20).
  - `--project`: 나만 쓰거나 팀이 합의한 repo. 작업 문서와 설정을 커밋한다(S1, S2, D2, D4).
  - `--project --local`: 팀이 합의하지 않은 repo. repo에 아무것도 커밋하지 않는다(사용자 결정 2026-12-02; D2, D4, G9). 작업 문서는 repo 밖 `~/.sstack/projects/<repo 키>/`에 둔다. repo 안에 두면 worktree 정리 때 지워진다(D15). repo별 사용자 폴더 구조는 auto memory와 gstack이 쓴다(D2, R10). Claude Code에는 이 폴더를 `permissions.additionalDirectories`로 허용한다(D4, D12). Codex 샌드박스의 `~/.sstack` 쓰기 설정은 확인하지 못해 넣지 않았다. 작업 문서를 커밋하지 않으므로 플레이북의 "커밋 기록이 승인 기록" 구조는 없다(근거 없음, 사용자 결정). `CLAUDE.local.md`·`.claude/settings.local.json`은 만들지 않는다. 있으면 팀 AGENTS.md를 직접 읽지 않고, gitignore된 파일은 새 worktree에 없다(D2).
- **plugin으로 만들지 않는다.** 개인 범위 설정으로 모든 repo에 적용되고(D6), plugin은 권한·샌드박스 같은 사용자 설정을 담지 못한다(D5, D25).
- **지원 OS:** macOS, Linux, Windows(native는 Git Bash 기준, 사용자 결정 2026-12-01). 훅은 bash + `jq`, shell form으로 등록한다(D7). Git for Windows에는 `jq`가 없어 따로 설치하고, `jq.exe`의 CRLF 출력은 훅이 지운다(G6). Git Bash는 프로세스 생성이 느려 훅은 프로세스를 적게 띄운다(R5, D7). skill 검사(pre-commit)는 PyYAML이 있는 Python을 `python3`, `python` 순으로 찾는다(G4). 샌드박스는 macOS·Linux·WSL2만(D12), native Windows의 `/ship` watch에는 Git for Windows가 필요하다(D16). Windows의 Claude Code는 claude.ai 계정이면 PowerShell 도구가 기본으로 켜져 있지만, Git Bash가 있고 `Bash(...)` deny 규칙이 있으면 자동으로 꺼진다(D27). sstack은 그런 deny를 두므로 Bash 도구만 쓴다. Codex 네이티브 에이전트는 명령을 PowerShell에서 실행한다(O9). PowerShell의 `bash`는 WSL bash일 수 있어, 공통 지침에 sstack 스크립트를 Git Bash로 부르라는 줄을 둔다(R24, 사용자 결정 2026-12-20). PowerShell 도구를 다시 켜는 설정(`CLAUDE_CODE_USE_POWERSHELL_TOOL=1`)은 두지 않는다. `Bash(...)` deny가 그 도구에는 적용되지 않기 때문이다(D27). 스크립트는 LF와 실행 권한으로 고정한다(D7). Windows symlink는 `mklink`(G2, G5, G7).
- **Claude Code를 띄우는 앱:** herdr는 Claude Code를 그대로 실행하는 터미널이라 다를 것이 없다. Paseo와 T3 Code는 Agent SDK로 띄우고 사용자·프로젝트·로컬 설정을 모두 읽으므로 지침, skill, 훅, deny가 적용된다(D31, R25). 두 앱은 권한 모드를 직접 정하므로 `defaultMode`는 앱 설정이 이긴다. T3 Code에서 `CLAUDE_CONFIG_DIR`를 따로 둔 계정은 `~/.claude`를 읽지 않아 sstack이 적용되지 않는다(R25). 훅 알림(`systemMessage`)이 보이지 않을 수 있어, 터미널이 아닌 앱에서 띄운 세션(`CLAUDE_CODE_ENTRYPOINT`가 `cli`가 아님)에서는 새 모델 알림을 에이전트가 첫 답에 전하게 한다.
- **샌드박스 안에서 설치:** 샌드박스는 `.claude` 설정 파일과 훅 폴더, `.git/config` 쓰기를 막는다(D12). `install.sh`는 먼저 쓸 수 있는지 보고, 막혔으면 아무것도 바꾸지 않고 샌드박스 밖에서 다시 실행하라고 알린다.
  - OS 동작은 `tests/smoke.sh`로 확인하고, `os-smoke.yml`이 Windows·macOS runner에서 같은 스크립트를 돌린다(G3, D9). 테스트를 워크플로가 아닌 파일에 두는 것은 비슷한 하네스와 같다(R5 planning-with-files, R6 OpenSpec; 사용자 결정 2026-12-10).

## 3. 구성 요소

### 3-1. 지침 파일
- **AGENTS.md가 원본, CLAUDE.md는 `@AGENTS.md` 한 줄.** 세 도구가 같은 지침을 읽는다(D2, O7, AG). compaction 뒤 CLAUDE.md는 다시 로드된다(D22).
- **넣을 것:** 정확한 빌드·테스트·린트 명령, 코드로 알 수 없는 주의점, 건드리면 안 되는 곳, 두 번 이상 지적한 것(D1, D2, T1, T7). 반복되는 리뷰 지적도 한 줄로(A9). 제품 원칙·설계 원칙·위협 모델 문서가 있으면 경로를 적는다. Boris Cherny는 `docs/PRODUCT.md`, `docs/DESIGN.md`, `docs/SECURITY.md`를 두고, 위협 모델이 없으면 Claude가 지나치게 조심한다고 했다(T11). 본인도 시험 중이라고 했으므로 파일을 만들게 하지는 않는다.
- **뺄 것:** 구조 설명, 코드로 알 수 있는 것, 대문자 강조, 예전 모델용 지시, 서브에이전트 위임 지시(D1, B11, T1, T3). 짧은 구조 지도를 권하는 의견(O1, T7)은 D1을 따라 넣지 않는다.
- **길이와 쓰는 방식:** 200줄 미만(D2). "하지 말 것"이 도움이 되고 일반 모범 사례는 해가 됐다(B1). 조건문은 덜 지켜졌다(L2). 지침 파일 효과는 연구마다 다르다(B1 +7~14%p, B11 강한 하네스에서는 군더더기). 그래서 두되 짧게 둔다.
- **나누는 기준:** 모든 작업용은 AGENTS.md, 언어·파일별은 `paths:` rules, 가끔 쓰는 절차는 skill, 한 repo의 개인 규칙은 `CLAUDE.local.md`(+ `.worktreeinclude`)(D2, D15).
- **작업 문서 규칙:** 구현할 때 필요한 세 줄만 공통 지침(`core/AGENTS.md`)에 두고, 문서를 만들고 확인하는 절차는 skill에 둔다(D1; 사용자 결정 2026-12-22). `--local` repo에도 같은 규칙이 필요하고, Codex에는 커밋하지 않는 repo별 지침 파일이 없다(O7). 작업 문서 폴더는 `.sstack` 표시 파일로 정한다. 도구 전용 표시로 판단하는 방식은 Spec Kit·OpenSpec과 같다(R19, R6). `work-docs.sh`가 아무것도 내지 않으면 sstack을 적용하지 않은 repo라 이 규칙을 쓰지 않는다.
- **멈춤 규칙:** 같은 검사를 세 번 고쳐도 실패하면 멈추고 실패 명령·에러·시도를 보고한다(A1, A2, A9. 모두 Claude Code 팀 글이라 독립 출처로 보기 어렵다. 사용자 결정 2026-12-02).
- **묻지 않고 정하기:** 구현 중 애매한 판단은 묻지 않고 정한 뒤 "정한 것 — 이유 — 틀렸을 때 비용"을 plan의 `## 결정·메모`(작업 문서가 없으면 마지막 보고)에 남긴다. 멈추고 묻는 것은 승인된 요구를 바꾸는 결정, 되돌리기 어려운 작업, 요청에 없는 인증·권한·비밀값 변경, 다른 사람이나 운영 환경에 영향을 주는 작업 네 가지뿐이다(A10, R12, R13. 사용자 결정 2026-12-20). 작은 부작용은 마지막 보고에 적는다. "멈추지 말고"라고 따로 적지는 않는다. 그런 문구는 다른 지시를 덜 따르게 할 수 있고, Claude Code에는 넣을 필요가 없다고 공식 가이드가 적었다(D28). 기록 위치는 따로 만들지 않고 plan을 쓴다(R12·R13은 커밋하지 않는 별도 파일을 쓴다).
- **테스트 먼저:** 테스트로 확인할 완료 기준과 버그 수정은 테스트를 먼저 쓰고 실패하는 것을 본 뒤 고친다. 한 번도 실패하지 않은 테스트는 무엇을 검사하는지 알 수 없다(A14). 12월 공식 글은 코드를 바꾸기 전에 완료 기준을 테스트로 쓰게 하고(A10), Best practices는 버그를 재현하는 실패 테스트를 쓴 뒤 고치게 한다(D1). 테스트가 맞지 않는 일(문서, 설정, 화면 모양)에는 적용하지 않는다. 테스트 파일 수정을 막는 훅은 두지 않는다. 새 테스트를 쓸 때마다 걸리고 셸 명령은 막지 못한다(A14). 테스트를 지우거나 느슨하게 바꿨는지는 `check-spec`이 본다. Opus 5.6은 작은 버그 수정 한 건에서 이 규칙이 없어도 테스트를 먼저 썼다(2026-12-27 서브에이전트로 한 번 비교). 써 보고 차이가 없으면 뺀다.
- **테스트 횟수와 작업 범위:** 고친 뒤 바꾼 것의 테스트를 한 번, 끝에는 `scripts/check.sh`를 한 번 돌리고, 여기서 뺀 느린 테스트는 PR의 CI가 맡는다. check.sh가 없거나 비어 있으면 전체 테스트를 한 번 돌린다. A11의 CLAUDE.md 예시는 "전체 테스트를 끝에 한 번"인데 무엇이 전체인지 정하지 않아, 느린 테스트가 많은 repo에서는 작업마다 오래 걸린다(사용자 지적 2026-12-27). A10은 PR 전에 통과해야 하는 검사를 check.sh에 모으고 느려서 뺀 것은 PR마다 CI가 돌리게 한다. 두 글의 규칙을 check.sh가 있는지로 이은 것은 그대로 적은 출처가 없다. 느린 테스트의 기본값 2분은 A10 예시 프롬프트의 값이고 측정한 기준은 아니다. CI가 느린 테스트를 돌리지 않으면 그 전체가 도는 곳이 없으므로 README에 CI에 넣으라고 적는다. 요청한 일만 하고 나머지는 보고에 적는다. 위험한 변경과 재현하기 어려운 버그는 예외다(A11). Opus 5.6은 확인을 더 많이 해서 오래 걸릴 때가 있다(A11). `check-spec`은 전체 테스트를 다시 돌리지 않는다(A12). Stop 훅은 이 규칙과 별개로 `check.sh`를 돌린다.
- **다른 에이전트의 말:** 경고나 반대는 규칙이 아니라 확인할 정보로 다룬다(A11, D28). 멈추는 경우 네 가지는 그대로 둔다. D28은 비슷한 문구가 일부 지시를 덜 따르게 했다고 하므로, 써 보고 멈춰야 할 때 안 멈추면 뺀다.

### 3-2. intent·spec·plan
- **산출물 연쇄:** PR 하나에 들어가는 작업은 spec 하나를 승인받고 구현한다. 공식 문서의 `SPEC.md` 하나와 같은 방식이다(D1; 사용자 결정 2026-12-22, intent를 먼저 승인하던 2026-12-07 결정을 바꿈). PR 하나보다 큰 기능은 PR 단위 표를 담은 intent 하나를 승인받고, 단위마다 spec을 승인받는다(S1; 단위 목록을 따로 승인하지 않는 것은 사용자 결정 2026-12-22). repo의 AGENTS.md가 문서 구성을 따로 정했으면 그것을 따른다. 플레이북(S1, 2026-08)은 plan 승인도 요구하지만, 최신 Best practices(D1, 2026-12-22 확인)는 spec을 쓴 뒤 새 세션에서 바로 구현하라고 하고 plan mode를 언급하지 않는다. Claude Code를 만든 Boris Cherny도 plan mode를 쓰지 않는다고 했다(T10). 그래서 plan 승인은 데이터 마이그레이션, 인증, 결제처럼 되돌리기 어려운 작업에만 둔다. 폭 110칸 이상의 전체 화면 터미널에서는 `/plan`이 사이드바로 열려 편집을 막지 않으므로(D10, v2.1.346) "plan mode"가 아니라 "보여 주고 승인받기"로 적는다.
- **언제·누가:** 여러 파일에 걸치거나 요구가 불분명할 때만 만든다(D1). 에이전트가 인터뷰해 초안을 쓰고 사람이 승인한다(S1, D1). 에이전트 혼자 만든 문서는 의도를 잘 담지 못했다(L1).
- **위치:** 작업 문서 폴더의 `intent/`, `spec/`, `plan/`에 작업 이름으로(S2). 폴더를 나눈 것은 근거 없음.
- **브랜치와 worktree:** 브랜치를 먼저 만들고 그 브랜치에서 문서를 쓴다. 동시에 여러 작업을 할 때만 `claude -w`로 worktree를 나눈다(D1, D15). `worktree.baseRef`는 기본값 `fresh`(사용자 결정 2026-12-02).
- **여러 PR로 나뉘는 기능:** intent는 기능에 하나이고 그 안의 `## 단위` 표에 PR 단위를 적는다. 단위마다 spec·plan·브랜치·PR을 하나씩 둔다. PR 하나보다 큰 작업은 intent가 되고(S1), 큰 변경을 독립 단위로 나눠 단위마다 PR을 연다(D26 `/batch`). 단위마다 spec을 두는 것, 기능 단위로 세로로 자르는 것, 마지막에 전체 연결을 확인하는 것은 공개 저장소 관례다(R6, R19, R20, R21, R22). 단위 목록을 `units/<기능>.md`에 따로 두던 방식(2026-12-08)은 승인이 한 번 더 필요해 intent에 합쳤다(사용자 결정 2026-12-22). PR 단위로 나누는 까닭은 사람이 리뷰하기 쉽게 하려는 것이다. 여러 PR을 merge까지 한 세션에서 이어 가는 절차는 두지 않는다. 공식 자료에서는 클라우드 세션이 하는 일이고(A10), 로컬 세션 하나로 하라는 자료는 없다(2026-12-25 확인). 예전 `units/` 파일을 옮기고 읽던 코드는 쓰던 repo(liftoff)를 옮긴 뒤 뺐다(사용자 결정 2026-12-25).
- **내용:** intent는 문제, 원하는 결과, 영향받는 사용자·시스템, 제약, 미해결 질문(S1, S2). spec은 문제, 원하는 결과(단위 spec에서는 intent에 있으므로 뺌), 요구, 범위 밖, 완료 기준, 검증 방법. 명시되지 않은 결함은 잘 예상되지 않는다(P8). 숫자나 경계는 입력과 기대 결과를 값으로 적는다. 말로만 적으면 같은 에이전트가 코드와 테스트를 같은 방향으로 틀릴 수 있다(A14). 자료끼리 안 맞는 곳은 사용자에게 묻고, 기준이 되는 스크린샷·스케치는 직접 보게 한다(A11). 구현은 새 컨텍스트에서 하므로 이미지는 파일로 두고 경로를 적는다. 폴더 `spec/<작업 이름>/`은 근거 없음. intent와 spec이 다르면 승인된 spec을 따른다. plan은 `## 결정·메모`만 필수다. 정한 것은 사람이 나중에 검토하는 데, 완료 기준을 확인한 명령과 결과는 `check-spec`이 근거로 쓴다. `## 작업 순서`(체크박스)는 세션을 여러 번 넘길 긴 작업에만 둔다. 항목마다 확인하고 체크하게 하던 규칙은 중간 검증과 단계 지시를 피하라는 권고에 따라 뺐다(A12; 사용자 결정 2026-12-22). 바뀌는 파일과 테스트 목록은 뺐다. 순서가 중요할 때만 단계를 적고 나머지는 목표로 지시하라는 공식 권고를 따른다(D30).
- **구현 시작:** spec을 저장한 뒤 `/clear`하고 구현을 시작한다. `SessionStart` 훅이 clear에서도 작업 문서 경로를 넣어, 사용자는 "구현해 줘"만 말하면 된다(D1, D7). plan mode로 plan을 승인받은 작업은 `showClearContextOnPlanAccept: true`로 승인하면서 컨텍스트를 비운다(D4).
- **작업 순서를 쓸 때의 항목:** 자기 테스트로 확인되는 가장 작은 결과 단위(R12, R4, R13, T9). 크기 숫자 기준은 근거 없음. 사람이 승인하는 plan이면 항목마다 확인 방법이 있는지 본다. 체크되지 않은 첫 항목이 다음 할 일이라 진행 파일을 따로 두지 않는다(R6, R12). plan을 파일로 두고 결과를 대조하면 약속이 더 지켜졌다(P7).
- **plan과 구현 맞추기:** plan은 규칙이 아니라 기록이라 구현하면서 고치고, 구현과 같은 커밋에 넣는다(S1, D28). 기준은 spec이다. 요청하지 않은 변경은 `check-spec`이 diff에서 찾고, PR에서 사람이 승인한다(D1, B6).
- **파일을 기준으로 삼는 이유:** compaction은 대화로만 준 규칙을 잃고 디스크에서 다시 읽을 수 있는 정보는 살린다(P2, B5). 가벼운 상태 파일이 무거운 하네스보다 나았다(P6, B4). 사람이 승인한 문서만 기준으로 삼는다(B6, S1).

### 3-3. skill (5개)

| skill | 하는 일 | 호출 | 근거 |
|---|---|---|---|
| `spec` | 질문으로 요구를 좁혀 spec을 승인받아 저장·커밋한다. 코드에서 추론한 것은 가정으로 밝혀 확인받는다. PR 하나보다 크면 단위 표를 담은 intent를 먼저 승인받고 단위마다 spec을 쓴다 | 자동 허용 | D1, S1, T1, T7, P7, R4, R12 |
| `check-spec` | 요구가 모두 구현됐는지, 경계 조건에 테스트가 있는지, 요청하지 않은 변경이 있는지 diff를 spec과 대조한다. 완료 기준은 구현 기록의 명령과 결과를 근거로 쓰고, 기록이 없거나 그 뒤 코드가 바뀐 것만 직접 실행한다(앱 동작은 `/verify`). 스타일은 다루지 않는다. 마지막 단위면 기능 전체 연결도 본다 | 자동 허용 | D1, D3, A1, A12, B6, P8 |
| `handoff` | plan의 `## 결정·메모`에 다음 세션에 넘길 내용을 남긴다 | 수동 | D1, S1, P2, A6 |
| `retro` | 끝난 세션을 보고 하네스 수정안과 changelog 초안을 제안한다. 반복된 실패는 테스트·린트·훅·eval 케이스·REVIEW.md 한 줄로 막는 안을 먼저 낸다. 기본 제공 `/insights`(D26)는 최근 세션 여러 개의 사용 방식을 보고서로 보여 주고, `retro`는 세션 하나에서 하네스 수정안을 낸다 | 수동 | R10, P4, E2, A10 |
| `consult` | 다른 에이전트 CLI(`codex exec`, `agy -p`)를 헤드리스로 불러 문서 경로와 질문을 넘긴다. 이름으로 부를 때만 쓴다 | 수동 | R10, R11, O8 |

- **`check-spec`은 작업 대화를 보지 않은 새 컨텍스트에서 판단한다.** 자기 검토는 원래 작업의 성공률을 낮췄다(D1, P8, A1). Claude Code에서는 `context: fork`, `background: false`(D3). 공식 자료끼리 다르다: Opus 5 가이드는 서브에이전트로 검증하라는 지시를 빼라고 하고(D30), Best practices는 새 리뷰어가 spec과 대조하는 것을 권한다(D1). 그래서 끝난 작업에 한 번, spec 대조만 하고 테스트를 겹쳐 돌리지 않는다(A12; 사용자 결정 2026-12-22). 구현 기록이 틀리면 놓칠 수 있고, Stop 훅과 CI에 든 검사는 거기서 걸린다.
- **`consult`는 기본 흐름 밖이다.** 다른 에이전트에 같은 일을 맡겨도 나아지지 않고(D1), 리뷰어 추가는 비용이 크게 늘었다(B7).
- **skill 본문은 도구 이름 없이 쓴다**(R13). 수동 전용 표시는 같은 폴더에 함께 둔다: Claude Code `disable-model-invocation`, Codex `agents/openai.yaml`, Antigravity는 설명에 적음(D3, O5, R13, AG).
- **설명과 분량:** 무엇을·언제를 앞에, `description`+`when_to_use` 1,536자 이내(D3, O5). 중요한 지시는 앞부분에. compaction 뒤 앞 5,000토큰만 다시 붙는다(D3, D22). 본문은 짧게(B3).
- **형식 검사(`check-skill.py`):** sstack 저장소의 pre-commit에서 검사한다(R8, R9, R10). 모든 repo에서 돌던 `PostToolUse` 훅은 같은 검사를 겹쳐 하므로 뺐다(D1 "훅은 적게", 2026-12-25). 실패는 공식 한도(이름 형식·64자, 1,536자 등), 500줄·꺾쇠·1,024자는 경고만(D3, 사용자 결정 2026-12-02).
- **기본 제공 skill과 이름을 겹치지 않는다**(그래서 `verify`가 아니라 `check-spec`, D3). `verify`는 repo마다 그 앱을 띄우는 방법을 적는 자리로 남긴다(3-7). skill은 적게, 설명이 겹치지 않게(L3). 부작용이 있는 skill은 수동 전용(D3). 직접 만들기 전에 기본 제공 기능을 먼저 쓴다(T1, D1).

### 3-4. 훅

| 훅 | 도구 | 하는 일 | 근거 |
|---|---|---|---|
| `PostToolUse` 포매터 | Claude Code (repo) | sstack이 넣지 않는다. CI가 포맷을 검사하고 몇 초 안에 끝나는 repo에서만 직접 넣는다 | D1 |
| `Stop` | Claude Code (repo, `--project` 템플릿) | 바뀐 것이 있으면 `scripts/check.sh` 실행. 실패하면 종료 코드 2로 되돌림, 세 번 되돌린 뒤에도 실패하면 통과 | D1, D7, A1, A10, T2 |
| `PreCompact` | Claude Code | 교정·금지 사항·미해결 에러를 요약에 원문으로 남기게 한 줄 지시 | D7, D22, A7 |
| `SessionStart` compact·clear | Claude Code(둘 다), Codex(compact) | 작업 문서 경로, 목표 한 줄, plan·단위 진행, 다음 항목, 최근 커밋 | D7, D14, D22, O6 |
| `SessionStart` startup | Claude Code | 처음 쓰는 모델이면 점검을 한 번 알림(4-2) | D7, D2 |
| git `pre-commit` | 모든 도구 (sstack 저장소) | 커밋되는 SKILL.md 검사 | D3, R8, R9, R10 |

- **강제 수단은 적게.** 훅과 deny는 잘못 발동하고 관리가 필요하다. "거의 항상" 지켜지는 것은 훅으로 옮기지 않는다(D1).
- **도구별:** Antigravity에는 compaction 이벤트가 없어 훅을 연결하지 않는다(AG). Codex는 `config.toml` `[hooks]`에 `SessionStart`만 두고 `/hooks`에서 신뢰한다. Codex `PreCompact`는 stdout을 쓰지 않는다(O6).
- **공통:** 훅은 입력 JSON의 `cwd`에서 git을 실행한다(D15). `if`는 권한 규칙 하나만 담는다(D7, D14). 오래 걸리는 검사는 매번 강제하지 않고 CI에서 돌린다(B3, P4, A10).
- **`Stop` 템플릿:** 검사 실패의 종료 코드 1은 훅 오류로 처리돼 Claude가 그냥 끝나므로 2로 바꾸고, 실패 출력은 stderr로 보낸다(A10, D7). 로컬에서도 실행한다. sstack의 적용 범위가 로컬 CLI이고, plan 승인을 뺀 만큼 자동 검사가 필요하기 때문이다. D1의 예시도 로컬과 클라우드를 나누지 않는다. A10의 예시는 훅이 샌드박스 밖에서 돈다는 이유로 클라우드에서만 돌리므로, check.sh에는 이 컴퓨터에서 직접 돌려도 되는 명령만 적는다. 끄려면 `SSTACK_STOP_CHECK=0`. 기본 브랜치와 같거나 마지막으로 통과한 뒤 바뀐 것이 없으면 건너뛴다(근거 없음, 질문에 답만 한 턴이 느려지지 않게). 세 번 되돌려 보낸 뒤 포기하는 것은 A10의 팀 관행이고, Claude Code 자체도 도구 호출 없이 연속 8번 되돌리면 끝낸다(D7). 실패 출력은 훅 출력 상한(D7) 때문에 끝 80줄·8,000자만 보낸다(A10). 요청하지 않은 곳을 고쳐야만 통과하면 고치지 말고 보고하게 한다. 요청과 훅이 충돌하면 Claude가 둘 사이를 오갈 수 있어서다(A15). 같은 이유로 검사가 통과하는 상태에서 시작하라고 README에 적는다. 세션별로 시도 횟수를 따로 센다. 세 번째에는 "못 고치면 보고하고 멈춘다"고 알려, `systemMessage`가 보이지 않는 앱에서도 사용자가 실패를 안다. 검사 명령을 찾지 못하면(종료 코드 127) 코드 문제가 아니라 PATH 문제이므로 되돌려 보내지 않는다(근거 없음). 클라우드 Project thread는 repo의 훅·deny를 읽지 않아 one-repo 클라우드 세션에서만 동작한다(A10). check.sh가 느리면 매 턴이 느려지므로 오래 걸리는 검사는 CI에 둔다(A10). 셸 형식으로 부른다. exec 형식은 Windows에서 `command`가 실제 실행 파일이어야 한다(D7).
- **`PreCompact`:** 기본 요약은 사용자 요청과 핵심 코드를 남기지만 초반의 자세한 지시는 잃을 수 있다(D22). 그래서 대화에만 있는 교정, 금지 사항, 미해결 에러만 원문으로 남기게 한 줄로 지시한다(A7). 작업 문서 경로는 `SessionStart` compact가 다시 넣으므로 여기서는 빼고, 여덟 가지 항목을 나열하던 지시도 뺐다(2026-12-25). Opus 5.6은 요약을 더 길게 쓴다(D28). 출력은 사실 문장으로(D7).
- **`SessionStart` compact:** 공식 가이드는 compact matcher로 핵심 컨텍스트를 다시 넣으라고 하고, 예시는 짧은 상기 문구와 `git log`다(D14). plan mode의 plan과 최근에 고친 파일의 경로(최대 5개)는 Claude Code가 다시 넣는다(D22). 공개 저장소 10곳은 경로와 현재 위치를 1~8KB로 넣고 문서 본문은 넣지 않는다(R5, R11, R20~R23. 사용자 결정 2026-12-08). 위치를 알려 주지 않은 파일은 쓰이지 않았다(P4).

### 3-5. 권한·샌드박스
- **auto 모드를 쓰고, 그 아래에 deny와 샌드박스를 둔다.** Anthropic은 auto 모드가 사람 승인보다 위험한 명령을 더 잡는다고 보고(A5), 논문과 커뮤니티는 결정적인 차단을 원한다(P10, C2). 공식 문서는 둘을 함께 쓰라고 한다(D1). 샌드박스는 실수를 줄이는 장치이지 보안 경계가 아니다(D12). `defaultMode: "auto"`는 사용자 설정에 고정한다(D4, D10). 터미널과 VS Code에서는 이미 기본값이다(D10). `claude -p`에는 `--permission-mode auto`(A5, D1).
- **deny:** `.env`, 키·인증서, `secrets/`, 홈 폴더의 `~/.ssh`와 `~/.aws` 읽기를 사용자 설정에서 막는다(D1, D4, D11, A10). `.env.example`처럼 값이 없는 예시 파일은 `!` 규칙으로 연다. `!` 규칙은 같은 파일에서 앞에 적힌 규칙만 풀어 주므로 `Read(.env.*)` 뒤에 둔다(D11). 예외 없는 보호 경로만 repo deny로(D1). `.claude/`는 이미 보호 경로다(D10, D12).
- **되돌릴 수 없는 명령 deny:** 기준은 "한 번 틀렸을 때 되돌릴 수 있는가"다. 커밋하지 않은 변경을 버리는 git 명령(`--hard`, `checkout --`, `stash drop`, `stash clear`, `clean`, `restore`)과 merge(`gh pr merge`, `gh api *merge*`)를 사용자 설정과 `--project` 템플릿에 둔다. merge를 막는 것은 작업한 Claude가 스스로 merge하지 않게 하려는 것이고, repo의 자동 merge 규칙(정책과 리뷰 결과로 정하는 것)은 막지 않는다(A2, A13). 사용자 설정은 클라우드로 가지 않는다(A10). merge를 실제로 막는 것은 GitHub 브랜치 규칙이다(A10). `gh api *merge*`는 merge 여부를 조회하는 `gh api`도 막으므로 확인은 `gh pr view --json state`로 한다. Bash 규칙은 명령 문자열만 보므로 `git checkout .` 같은 다른 형태는 auto 모드 분류기에 남는다(A10, D11). push는 막지 않는다(D16).
- **검사 파일 수정 deny:** `--project` 템플릿은 `.claude/hooks/**`, `.claude/settings*.json`, `scripts/check.sh`의 Edit을 막는다. Claude가 검사를 고쳐 통과시키지 못하게 한다(A10, D11). 고칠 때는 사람이 직접 고친다. 처음 채우는 것은 `install.sh --project --check '<명령>'`으로 에이전트가 할 수 있고, 이미 명령이 있으면 `--check`는 바꾸지 않는다.
- **샌드박스:** `sandbox.enabled: true`(D1, D12). 막힌 명령의 재실행은 기본 승인 흐름에 맡긴다. `allowUnsandboxedCommands`·`failIfUnavailable`은 선택·관리형 배포용이라 두지 않는다(D12, 사용자 결정 2026-12-02). 빌드가 막히면 필요한 경로·도메인만 허용한다(D12). `consult`의 CLI는 `allowWrite`·`allowedDomains`를 먼저, 안 되면 `excludedCommands`(D12). 리다이렉트나 `$(...)`가 섞인 호출은 `excludedCommands`가 적용되지 않아 그런 형태 없이 부른다(D12).
- **`/ship`을 막는 설정을 두지 않는다:** repo의 deny `Bash(git push *)`, ask `Bash(git *)`(D16).
- **그 밖:** 대화로 말한 경계는 deny·ask 규칙으로 옮긴다. compaction에서 사라지기 때문이다(D1, D10, D11). 반복 차단은 `/permissions`나 `autoMode` 설정으로 푼다(D1, D10, D11). "다시 묻지 않기"로 넓은 허용을 쌓지 않고, `settings.local.json`은 커밋하지 않는다(P10, P11, C2). 권한에 대신 답하는 도구는 쓰지 않는다(L7). Codex는 `on-request` + `auto_review`, 헤드리스는 기본 read-only(O2, O8).

### 3-6. 컨텍스트 운영
- **한 세션에 작업 하나.** 동시에 여러 작업은 worktree로 나누고(D1, D15, T7), worktree 루트에서 시작한다(D15).
- **spec을 승인하면 컨텍스트를 비우고 구현한다.** 공식 문서가 새 컨텍스트를 권하는 시점은 구현 시작이다(D1, D27; 사용자 결정 2026-12-02). 요약만으로 이어 간 작업은 망가지기 쉽다(P3). 관련 없는 작업으로 넘어갈 때도 `/clear`(D1, T7).
- **서브에이전트:** 역할 에이전트를 만들지 않고 위임 지시도 두지 않는다. Claude가 스스로 위임한다(D1). 서브에이전트는 입출력이 분명한 작업에서만 도움이 됐다(B10). fork 모드는 기본값(D19).
- **구현하는 세션은 확인한 명령과 결과를 기록하고, 완료 판단은 `check-spec`이 한다.** 작업 보고의 37%에 사실과 다른 주장이 있었다(B6). 그래서 결과 줄까지 남긴다(D1). 같은 세션에 "다시 검증하라"는 지시를 겹쳐 두지 않는다. Opus 5부터는 과한 검증으로 이어진다(D30, A12).
- **기본은 순차, 병렬은 조건이 맞을 때만.** 같은 코드를 건드리는 병렬은 성공률이 크게 떨어졌다(P12, P13, R12). 항목별 파일이 겹치지 않고 의존이 없을 때만 병렬(D1, D19). `worktree.baseRef`가 기본값이라 병렬 서브에이전트에 worktree 격리 지시는 두지 않는다(D15).
- **`/goal`은 지켜보지 않는 긴 구현에서만**, 멈춤 조건과 함께(D1, D18). 잘못 가면 `/rewind`, 두 번 교정해도 틀리면 `/clear` 뒤 새로(T1, D1).
- **auto compaction:** Claude Code 기본값(`auto`, 1M 모델은 400K). `autoCompactWindow`를 적지 않고 `/autocompact`로 모델별 값을 저장하지 않는다(D21; 사용자 결정 2026-12-08). 참고: P2, R14. 훅으로 compaction을 일으킬 수 없다(D7). 같은 단계 안에서 출력이 쌓이면 `/compact <다음 방향>`(D1, D22). 요약에는 한 줄만 더한다(3-4).
- **그 밖:** auto memory는 켜 두고 지켜야 하는 규칙은 AGENTS.md에(D2). 쓰지 않는 MCP는 끈다(D1, R9, B2). `/context all`로 로드를 확인한다(D1, D2, T1).

### 3-7. 검증과 PR
- **검증 단계:** 완료 기준 확인과 구현 끝의 검사(3-1)는 구현 세션이 하고, 멈추기 전에는 Stop 훅이 `scripts/check.sh`를 돌린다(3-4). 작업 단위는 `check-spec`(3-3). 리뷰어는 작업 대화를 보지 않은 하나(P8, D1). 리뷰를 반영한 뒤에는 구현 끝의 검사를 다시 돌린다(P8). 리뷰어를 겹겹이 쌓지 않는다(B7, A1). 싼 검사를 먼저 두고 과한 필수 검증은 두지 않는다(A1, A2, B3, P4).
- **Claude Code 연결층:** 앱 동작은 `/verify`. repo에 `verify` skill이 있으면 기본 제공 `/verify` 대신 쓰이고, Claude Code의 커밋 지침이 커밋 직전에 실행하라고 지시한다. 강제는 아니고, 세션을 시작할 때 있던 skill만 해당한다(D3, A10). 앱을 실제로 돌려 보는 것이 테스트보다 중요하다는 것은 Claude Code 팀의 권고이고(A1), Boris Cherny도 확인할 방법을 주는 것이 좋은 결과에 가장 중요할 것이라고 했다(A2, T11). 그래서 `install.sh --project`가 없으면 알리고 방법을 README에 둔다. 파일은 `/verify`가 스스로 기록하므로(D3) 빈 틀을 만들지 않는다. DB나 환경 변수 파일처럼 켜기 전에 준비가 필요한 앱은 `/run-skill-generator`로 켜는 순서를 먼저 기록하게 한다(D3, A15). 하위 폴더의 skill은 세션 시작 때 로드되지 않아 커밋 직전 지시에서 빠지고, 샌드박스가 켜져 있으면 작업 중에도 로드되지 않으므로 루트 하나를 권한다(D3). 코드 리뷰는 `/code-review`(D1, D17).
- **대상 repo의 CI:** PR 테스트와 필수 status check가 있어야 한다. `/ship` watch의 커밋에는 git 훅이 돌지 않는다. auto-merge는 sstack이 켜지 않는다. 위험 등급과 리뷰로 정하는 규칙을 갖춘 repo에서는 그 규칙을 따른다(A2, A13).
- **PR:** `check-spec` → `/ship`(PR, `/code-review`, 최대 7일 watch). merge는 사람이나 repo의 자동 merge 규칙이 한다(D16, A9, A13). 구현한 세션에서 실행하고, 규칙 파일은 먼저 직접 커밋한다. watch 지시는 `.claude/skills/steward/SKILL.md`에(D16). watch는 base branch에 merge할 수 있는 사람을 모두 신뢰하는 repo에서만 돌린다(D16). 다른 도구는 `gh pr create` → 리뷰 → 사람이 merge(R13).

## 4. 하네스 개선 루프

### 4-1. 언제 하나

| 언제 | 무엇을 | 근거 |
|---|---|---|
| 같은 지적을 두 번째 했을 때 | 기계적으로 검사할 수 있으면 훅·린트, 안 될 때만 지침 한 줄. 지침이 원인인지 먼저 확인 | D1, D2, T2, P1, P4, L1, L4 |
| 기능 하나가 끝났을 때 | `retro`로 수정안을 받고 오래 쓸 것만 적용 | R10, P4 |
| skill을 고칠 때 | eval로 skill이 있을 때와 없을 때를 비교(4-4) | D3, E1 |
| 모델이 바뀌었을 때 | `/doctor prompt-audit`. 필요하면 `/skill-doctor`, eval 재실행, 안 쓰는 훅·규칙 빼 보기 | D1, D2, D3, A12, L5, T3 |
| 매주, Claude에게 맡겨서 | 안 쓰는 코드 지우기, 가끔 실패하는 테스트 고치기, 문서를 코드와 맞추기, CI 시간 줄이기 | T11, A1 |
| 가끔 (작업하는 repo마다) | 최근 merge된 PR 50개의 리뷰 댓글과 revert에서 두 번 이상 나온 문제를 찾아, CI나 REVIEW.md가 아직 못 잡는 것에 테스트·린트 규칙, 안 되면 REVIEW.md 한 줄을 제안받는다. 그 repo에서 로컬로 실행한다(클라우드에서는 `gh pr`가 동작하지 않음). `retro`는 세션 하나만 보므로 여러 PR에 걸친 반복은 여기서 잡는다 | A10 (사용자 결정 2026-12-20) |
| 느리거나 사용량이 많을 때 | `/usage`로 확인 | D1, D23 |

- 매 세션 자동으로 고치지 않는다. 한 작업의 교훈은 다른 작업에 맞지 않았다(P4). 한 번 지적으로 바로 규칙을 만들지 않는다(L1, A1).

### 4-2. 자동으로 알려 주는 계기
감지와 제안은 자동, 적용은 사람이 승인한다(O4, B2, E2, E3).
- **`retro`:** 사용자가 부를 때만 한다. 작업마다 권하던 것은 뺐다. 세션마다 돌아보라는 공식 자료가 없다(2026-12-25 확인). 공식 글이 몇 주마다 하라는 것은 merge된 PR의 리뷰와 revert를 모아 보는 일이고(A10), 4-1절에 따로 있다.
- **새 모델 알림:** `SessionStart` startup 훅이 `.state/seen-models`에 없는 모델이면 한 번 알리고 바로 기록한다. 모델이 바뀌면 `/doctor prompt-audit`으로 예전 모델용 지침을 찾으라는 권고(D1, D2, A12)만 따른다. 30일 주기, 1·2·7일 재알림, 점검 완료 기록(`audit-done.sh`)은 공식 권고보다 강해서 뺐다(2026-12-01·02 사용자 결정을 2026-12-25에 바꿈). 여러 모델을 오가며 써도 모델마다 한 번만 알린다. 첫 실행은 기준만 적는다.

### 4-3. 기록과 반영
- **`HARNESS_CHANGELOG.md`:** 0.1.0 이후 하네스를 고칠 때마다 한 줄(날짜, 변경, 이유, 예상, 결과, 모델). `retro`가 초안을 쓰고 사용자가 승인한다(E1, G1). 이유와 모델을 적어 두면 예전 모델용 규칙을 골라 걷어 낼 수 있다(T3, E3). 남긴 변경도 다시 평가한다(P4). 0.1.0까지의 결정은 이 구성안에 있다.
- **적용 위치:** sstack 수정은 `~/agent-harness`에서 연 세션에서 한다. symlink 대상은 다른 repo 세션에서 직접 고쳐지지 않는다(D2, D12). 한 프로젝트에만 맞는 것은 그 프로젝트에.
- **요약 품질 점검(선택):** `PostCompact` 훅으로 요약을 저장해 본다(D7, A7).

### 4-4. 평가 방법
- 맞는 하네스는 모델과 작업마다 달라 자기 작업으로 평가한다(P9, B8). 금지 규칙은 함부로 걷어 내지 않는다(B1). 빠른 검사(`check-skill.py`)를 먼저, 무거운 검사(eval)는 위험을 줄일 때만(E1).
- **skill eval:** 케이스는 `evals/evals.json`, git 상태는 `evals/scaffold/<id>.sh`가 만들고, `run-skill-eval.sh`가 skill 있이/없이 `claude -p`를 돌려 `summary.md`를 남긴다. 판정은 사람이 한다. 셋업 스크립트 방식은 D8, E1, R15, R16, R17, R10, R12에 공통이다. 결과가 주관적인 skill은 케이스를 가볍게 둔다(R8).
- **CI eval은 두지 않는다:** `skill-eval.yml`과 `harness-evals/`는 만든 뒤 한 번도 쓰이지 않아 뺐다(2026-12-01 결정을 바꿈). skill을 바꿨을 때 `run-skill-eval.sh`를 직접 돌린다.

## 5. 넣지 않는 것
- 항상 켜진 skill 라우터(R4). 역할 에이전트 수십 개, 모델 라우팅, 비용 추적기, 대시보드(R9, R10, R11).
- skill·규칙 모음 통째 설치, 설치 방법 겹쳐 쓰기(L3, R9, R11).
- 자동으로 하네스를 고치는 학습 훅(P4, L4).
- 클라우드 Projects로 옮기기. Boris Cherny는 거의 모든 일을 Projects에서 한다(T11). 하지만 클라우드 thread는 `~/.claude`와 repo의 훅·deny를 읽지 않고(D32), 로컬에서 쓰는 것이 sstack의 적용 범위다. 그도 사람마다 맞는 방식이 다르다고 했다.
- plan 말고 따로 두는 진행 파일. 진행은 `plan/<작업 이름>.md` 하나가 맡고, 기준은 사람이 승인한 spec이다(B6, S1).
- 사용자 메시지를 기록하는 `UserPromptSubmit` 훅(사용자 결정), 매 턴 plan을 다시 넣는 훅.
- repo의 Bash용 `PreToolUse`·`PermissionRequest` 훅. 있으면 VS Code와 Desktop에서 `/ship`이 커밋과 push를 건너뛸 수 있다(D16, 2026-12-25 확인).
- 커밋마다 plan 수정을 요구하는 규칙, plan 내용 형식 검사(S1, R6). plan의 파일 목록과 커밋을 대조하는 commit-msg 훅(2026-12-22 제거. 파일 목록을 plan에 두지 않는다).
- Antigravity 훅 연결(AG). `consult`를 기본 흐름에 넣기(D1, B7).
- `.claude/settings.json` ask 규칙(D10), push 전 확인 ask 규칙(D16).
- PR을 막는 CI eval, 형식 검사 실패 때 eval 자동 재실행(D3, E1). `claude plugin eval`(D8).
- 훅으로 compaction을 일으키는 장치(D7).
