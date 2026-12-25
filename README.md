# sstack

코딩 에이전트가 작업 의도를 잃지 않고, 깨끗한 컨텍스트로 일하며, 사람이 덜 끼어들어도 되게 하는 얇은 개인 하네스다. Claude Code, Codex CLI, Antigravity CLI(`agy`)에서 쓰며 macOS와 Windows(Git Bash)를 지원한다.

skill 5개, Claude Code 훅 2종(`SessionStart`, `PreCompact`), 공통 지침(`core/AGENTS.md`), 도구별 설정, 설치 스크립트로 이루어진다. 설계와 근거는 [`docs/DESIGN.md`](docs/DESIGN.md)(이하 구성안)에 있다.

## Workflow

1. **브랜치.** 작업용 브랜치에서 시작한다. 동시에 여러 작업을 할 때만 `claude -w <이름>`으로 worktree를 나눈다.
2. **정의.** `spec`이 질문으로 요구를 좁혀 spec(문제, 요구, 완료 기준, 검증 방법)을 쓰고 승인받는다. PR 하나에 들어가지 않는 기능이면 PR 단위 목록을 담은 intent 하나를 먼저 승인받고, 단위마다 브랜치·spec·PR을 하나씩 둔다. 여러 단위를 이어서 맡길 때는 그 단위들의 spec을 한 번에 승인할 수 있다.
3. **구현.** `/clear` 뒤 "구현해 줘"라고 하면 된다. SessionStart 훅이 작업 문서 경로를 넣고, Claude가 `plan/<이름>.md`에 정한 것과 확인한 결과를 적으면서 구현한다. plan은 따로 승인하지 않는다. 데이터 마이그레이션, 인증, 결제처럼 되돌리기 어려운 작업만 plan을 먼저 보여 주고 승인받는다. 멈추기 전에는 Stop 훅이 `scripts/check.sh`를 돌린다.
4. **확인.** `check-spec`이 새 컨텍스트에서 구현을 spec과 대조해 근거와 함께 보고한다. 구현하면서 남긴 실행 기록을 쓰고, 기록이 없는 기준만 직접 실행한다.
5. **제출.** `/ship`(Claude Code) 또는 `gh pr create`로 PR을 연다. merge는 사람이나 repo의 자동 merge 규칙이 하고, 작업한 Claude는 하지 않는다(deny). 여러 단위를 이어서 맡기는 방법은 While you are away에 있다. 그때는 `/ship`이 아니라 `gh pr create`를 쓴다(`/ship`의 watch는 merge되거나 브랜치를 바꾸면 끝나고, 도는 동안 Claude가 쓸 수 있는 명령이 제한된다).

작업 문서(intent·spec·plan)는 repo 루트나 repo 밖 `~/.sstack/projects/<repo 키>/`에 있다(Apply to a project). repo에 있으면 커밋하고, repo 밖이면 저장만 한다. 지금 작업 이름은 `work-docs.sh --name`이 정한다: 브랜치 이름에서 `worktree-`를 떼고 `/`를 `-`로 바꾼 것이고, 브랜치 이름과 다르게 쓰려면 `work-docs.sh --set-name <이름>`으로 연결한다(연결은 브랜치마다 git 설정에 저장되고 커밋되지 않는다). compaction이나 `/clear` 뒤에는 SessionStart 훅이 있는 문서의 경로, 목표 한 줄, plan 진행과 다음 항목, 단위 진행을 넣는다.

## Skills

| Skill | Invoke | What it does |
|---|---|---|
| [`spec`](core/skills/spec/SKILL.md) | 자동 | 질문으로 요구를 좁혀 spec을 승인받고 저장한다(repo에 있으면 커밋). PR 하나보다 크면 PR 단위 목록을 담은 intent를 먼저 승인받는다. |
| [`check-spec`](core/skills/check-spec/SKILL.md) | 자동 | 빠진 요구, 테스트 없는 경계 조건, 요청하지 않은 변경을 근거와 함께 보고한다. 실행 기록이 없는 완료 기준만 직접 실행한다. 마지막 단위면 기능 전체 연결도 확인한다. |
| [`handoff`](core/skills/handoff/SKILL.md) | `/handoff` | 세션을 비우기 전에 다음 세션이 이어 갈 내용을 plan에 남긴다. |
| [`retro`](core/skills/retro/SKILL.md) | `/retro` | 끝난 세션을 돌아보고 하네스 수정안을 제안한다. 적용은 승인한 것만 한다. |
| [`consult`](core/skills/consult/SKILL.md) | `/consult codex\|agy` | 다른 에이전트 CLI에 작업 문서와 질문을 넘겨 두 번째 의견을 받는다. |

## Hooks

| Hook | What it does |
|---|---|
| `SessionStart` (`startup`) | 처음 쓰는 모델이면 예전 모델용 지침을 점검하라고 한 번 알린다. |
| `SessionStart` (`compact`, `clear`) | 지금 작업의 문서 경로, 목표 한 줄, plan 진행과 체크되지 않은 첫 항목, 단위 진행, 최근 커밋을 넣는다. |
| `PreCompact` | 교정한 내용, 금지 사항, 해결하지 못한 에러를 요약에 원문으로 남기게 한다. |

Codex에는 `SessionStart`(`compact`)만 걸고, Antigravity에는 훅을 걸지 않는다.

## Install

skill·훅이 `~/agent-harness/core/scripts`를 부르므로 `~/agent-harness`에 clone한다. 다른 곳에 clone했으면 설치 스크립트가 `~/agent-harness` 링크를 만든다. Windows에서는 Git Bash에서 실행한다.

```bash
git clone https://github.com/sena-1212/sstack.git ~/agent-harness
cd ~/agent-harness
./install.sh --host claude          # 필요하면 --host codex, --host agy
```

- 이미 `~/.claude/settings.json`이 있으면 sstack이 맡은 항목만 합친다. 직접 정한 값과 다른 도구(herdr 등)의 훅은 그대로 둔다. 바뀔 내용을 먼저 보여 주고, `--yes`를 붙이면 백업한 뒤 쓴다. `~/.codex/config.toml`은 합치지 않고 통째로 바꾸므로 지킬 값이 있으면 `--yes` 전에 확인한다.
- 업데이트: `git pull` 뒤 `./install.sh --host claude --yes`를 다시 실행한다.
- 설치 위치에 있던 파일은 `~/.agent-harness-backup/<시각>/`으로 옮긴다.
- `--host claude`는 `~/.sstack`(repo 밖 작업 문서 폴더)을 Claude Code의 작업 폴더 밖 접근 허용 목록(`permissions.additionalDirectories`)에 넣는다.
- 설치 뒤 Claude Code 새 세션에서 `/context all`로 지침과 skill이 로드됐는지 본다. Codex는 `/hooks`에서 SessionStart 훅을 신뢰한다.

plugin이 아니라 clone + `install.sh` 방식인 이유는 plugin이 권한·sandbox·`env` 같은 사용자 설정을 담지 못하기 때문이다(구성안 2장).

## Requirements

- 공통: `git`, `jq`. sstack의 skill을 고칠 때만 Python과 PyYAML(`python -m pip install pyyaml`)이 필요하다(커밋할 때 `SKILL.md`를 검사).
- Windows
  - Git for Windows. 훅은 Git Bash로 실행된다. 에이전트가 sstack 스크립트를 부를 때도 공통 지침에 따라 Git Bash를 쓴다(PowerShell 도구나 Codex에서 불러도). 그래서 터미널은 PowerShell을 써도 되고, `install.sh --project` 같은 명령은 에이전트에게 맡겨도 된다. 직접 실행할 때만 Git Bash 창에서 실행한다.
  - jq는 Git for Windows에 없다: `winget install jqlang.jq`
  - Python: `winget install 9NQ7512CXL7T -e`(Python install manager). 명령은 `python`을 쓴다.
  - symlink를 위해 개발자 모드를 켠다(설정 > 시스템 > 고급 > For developers).
  - native Windows에서는 Claude Code sandbox가 동작하지 않아 샌드박스 없이 실행된다. sandbox가 필요하면 WSL2에서 쓴다.
- Linux·WSL2: sandbox용 `bubblewrap`, `socat`

## Apply to a project

작업할 repo 루트에서 실행한다. Claude에게 "sstack 적용해줘"라고 해도 된다. 이미 있는 파일은 덮어쓰지 않고, 다시 실행해도 결과가 같다.

```bash
~/agent-harness/install.sh --project           # repo에 커밋하는 방식
~/agent-harness/install.sh --project --local   # 커밋하지 않고 내 컴퓨터에만 두는 방식
```

| | `--project` | `--project --local` |
|---|---|---|
| When | 그 repo를 나만 쓰거나, 팀이 하네스 사용에 합의했을 때 | 여러 사람이 쓰는데 팀이 합의하지 않았을 때 |
| Work docs | repo 루트의 `intent/`·`spec/`·`plan/` (커밋) | `~/.sstack/projects/<repo 키>/` (커밋 안 함) |
| Repo files | `AGENTS.md`, `CLAUDE.md`(`@AGENTS.md`), `.claude/settings.json`, `.claude/hooks/on-stop.sh`, `scripts/check.sh`, `.gitignore`·`.gitattributes`·`.worktreeinclude` 줄, `.sstack`(적용 표시) | 없음 (`.git/info/exclude`에 `.claude/worktrees/`만 더함) |

- 작업 문서 규칙은 두 방식 모두 사용자 지침(`~/.claude/CLAUDE.md`, `~/.codex/AGENTS.md`)에 있다. `--project`로 만든 `AGENTS.md`에는 그 repo의 명령어와 주의할 점을 채운다.
- `scripts/check.sh`의 `checks`에 그 repo의 빠른 검사 명령을 적는다. 바뀐 것이 있으면 Stop 훅이 Claude가 멈추기 전에 이 파일을 실행해, 실패하면 되돌려 보낸다(세 번 되돌린 뒤에도 실패하면 멈추게 둔다). 훅은 샌드박스 밖에서 돌므로 이 컴퓨터에서 직접 돌려도 되는 명령만 적는다. 끄려면 `SSTACK_STOP_CHECK=0`을 둔다.
- `scripts/check.sh`가 비어 있으면 `install.sh --project --check '<명령>'`으로 채운다(여러 번 쓸 수 있다). Claude에게 "이 repo의 빠른 검사 명령을 정해서 채워줘"라고 맡겨도 된다. 한 번 채운 뒤에는 Claude가 고치지 못하고 사람이 직접 고친다.
- `--project`로 만든 파일은 확인한 뒤 직접 커밋한다.
- sstack을 업데이트한 뒤 `--project`를 다시 실행하면 sstack이 관리하는 부분만 최신으로 맞춘다. `.claude/settings.json`에는 템플릿의 deny와 훅 중 빠진 것만 더하고 직접 넣은 항목은 그대로 둔다. `.claude/hooks/on-stop.sh`는 템플릿으로 덮어쓰고, 예전 버전이 넣은 `.githooks/commit-msg`는 지운다. 예전 방식의 `units/<기능>.md`는 `intent/<기능>.md`의 `## 단위`로 옮기고 spec과 plan에 적힌 경로도 고친다. `units/`를 고치는 중인 브랜치가 있으면 먼저 merge한 뒤 실행한다. `AGENTS.md`, `CLAUDE.md`, `scripts/check.sh`는 건드리지 않는다. 바뀐 파일이 있으면 그 repo에 커밋한다.
- repo 키는 origin URL(없으면 공유 `.git` 폴더 경로)로 만든다. 같은 repo의 모든 worktree가 같은 작업 문서 폴더를 쓴다.
- 기본 브랜치가 `main`이 아니면 `git remote set-head origin -a`로 `origin/HEAD`를 맞춘다.

## Verify skill

앱을 실제로 띄워 확인하는 방법을 repo의 `.claude/skills/verify/SKILL.md`에 적어 두면, Claude Code가 Claude에게 커밋하기 직전에 그 skill을 실행하라고 지시한다(문서나 테스트만 바꾼 커밋은 빼고). 강제는 아니라서 건너뛸 수 있고, 파일을 만든 다음 세션부터 적용된다.

1. 바꾼 것이 있을 때 그 repo의 Claude Code에서 `/verify`를 실행한다. 앱을 띄우는 방법이 아직 기록돼 있지 않으면, 성공한 방법을 이 파일에 적는다.
2. 파일을 보고, 바꾼 기능을 깨 보는 방법(이상하거나 큰 입력, 중간에 끊기, 같은 동작 두 번)을 한두 줄 더한 뒤 커밋한다. 커밋마다 돌 수 있으므로 몇 분 안에 끝나게 한다.

앱이 여러 개여도 repo 루트의 파일 하나에 앱별로 적는다. 하위 폴더의 skill은 세션을 시작할 때 로드되지 않아 커밋 직전 지시에 들어가지 않는다. `/verify`가 하위 폴더에 기록했으면 루트로 옮긴다. `scripts/check.sh`는 린트·타입 검사처럼 빠른 것을, verify는 앱의 동작을 본다.

## While you are away

여러 단위를 맡기고 자리를 비울 때 준비할 것이다.

- **merge할 주체:** Claude는 직접 merge하지 않는다. CI와 리뷰가 통과하면 merge하는 workflow가 repo에 없으면, 앞 PR에 의존하지 않는 단위까지만 하고 멈춘다. deny 규칙은 명령 글자만 보므로, GitHub에서 main에 PR과 CI 통과를 필수로 하고 관리자에게도 적용한다.
- **승인:** 맡길 단위의 spec을 미리 한꺼번에 승인한다. 데이터 마이그레이션, 인증, 결제 단위는 plan 승인에서 멈추므로 plan까지 미리 승인하거나 빼고 맡긴다.
- **컴퓨터:** 절전을 끄고 세션을 열어 둔다.
- **맡기는 말:** `/clear` 뒤 아래처럼 보낸다. `/goal`은 조건을 채울 때까지 다음 턴을 이어 가게 해, 중간 보고만 하고 멈추는 일을 줄인다.

```text
/goal 1~3번 단위의 PR이 모두 merge됐다. 또는 남은 단위가 모두 막혀서 무엇이 막는지 보고했다.
나는 자리에 없으니 작은 결정은 직접 하고 기록해 줘.
필요한 것에 접근할 수 없거나 테스트가 잘못된 것 같으면, 한 데까지 push하고 무엇이 막는지 남겨 줘.
```

## Works with

로컬 Claude Code를 쓰는 도구면 따로 설정할 것이 없다. Windows에서 WSL을 쓰면 sstack도 그 WSL 안에 설치한다(Windows와 WSL의 홈 폴더가 다르다).

| | 적용되는 것 | 알아 둘 점 |
|---|---|---|
| 터미널의 Claude Code, herdr | 전부 | herdr가 `~/.claude/settings.json`에 넣은 훅은 설치할 때 그대로 둔다. |
| Paseo, T3 Code | 지침, skill, 훅, deny | 권한 모드는 앱에서 고른 것이 쓰인다. 훅 알림이 화면에 안 보일 수 있어 Claude가 답에서 전한다. T3 Code에서 `CLAUDE_CONFIG_DIR`를 따로 둔 계정에는 적용되지 않는다. |

## Upkeep

- **모델이 바뀌었을 때:** 처음 쓰는 모델로 Claude Code를 열면 SessionStart 훅이 한 번 알린다. `/doctor prompt-audit`을 돌려 예전 모델에 맞춘 지침을 찾는다.
- **정기 작업:** `/schedule`로 매주 맡길 수 있다. 클라우드에서 돌아 `~/.claude`의 sstack 지침과 훅은 적용되지 않으므로 main 브랜치 보호를 먼저 켠다. 이런 것이 잘 맞는다: 쓰지 않는 코드 지우기, 가끔 실패하는 테스트의 원인 고치기, 문서를 코드와 맞추기, CI 시간 줄이기.
- **반복되는 버그:** 가끔 그 repo에서 "최근 merge된 PR 50개의 리뷰 댓글과 revert에서 두 번 이상 나온 문제를 찾아 테스트, 린트 규칙, 안 되면 REVIEW.md 한 줄을 제안해 줘"라고 맡긴다. `gh`가 필요해 로컬에서 한다.
- **하네스 고치기:** `/retro` 제안 중 승인한 것만 적용하고 `HARNESS_CHANGELOG.md`에 한 줄 남긴다. 언제 무엇을 하는지는 구성안 4-1절에 있다.

## Repo layout

```text
core/AGENTS.md                공통 작업 습관
core/skills/<이름>/           SKILL.md, evals/(케이스, scaffold)
core/hooks/                   session-start.sh, pre-compact.sh
core/scripts/                 check-skill.py, run-skill-eval.sh, work-docs.sh
core/templates/project/       install.sh --project가 repo에 만드는 파일
hosts/claude, hosts/codex/    도구별 설정 (agy는 core를 연결만 함)
install.sh                    --host: 컴퓨터 설치, --project [--local]: repo 적용
.githooks/pre-commit          커밋되는 SKILL.md 검사
.github/workflows/            os-smoke.yml
tests/smoke.sh                install.sh·훅·git 훅 스모크 테스트 (os-smoke.yml이 실행, 로컬: bash tests/smoke.sh)
docs/DESIGN.md                구성안 (규칙과 근거)
docs/SOURCES.md               구성안의 출처 목록
```

## Checks

- **skill eval:** `bash core/scripts/run-skill-eval.sh core/skills/<이름>`. 임시 git 저장소에서 skill이 있을 때와 없을 때 `claude -p`를 한 번씩 실행하고 `eval-results/<skill>/summary.md`에 남긴다. 판정은 사람이 한다. 같은 이름의 skill이 `~/.claude/skills`에 설치돼 있으면 "없을 때"에도 그 skill이 쓰이므로, 비교하려면 설치하지 않은 환경에서 돌린다.
- **OS 확인:** `os-smoke.yml`이 push마다 Windows·macOS에서 `tests/smoke.sh`로 `install.sh`, 훅, git 훅을 실행한다. 같은 테스트를 로컬에서 `bash tests/smoke.sh`로 돌릴 수 있다(진짜 HOME은 건드리지 않음). Actions에서 `with_claude`를 체크해 수동 실행하면 Claude Code를 실제로 띄워 훅 호출을 확인한다(시크릿 `CLAUDE_CODE_OAUTH_TOKEN` 필요, 구독 사용량을 씀).
