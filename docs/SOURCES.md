# sstack 구성안 출처

`docs/DESIGN.md`의 출처 코드(D1, S1, P2 …)가 가리키는 자료다.

로컬 사본 경로는 조사 폴더 `agent-context-research/thin-harness/` 기준이다. 논문은 저자 신뢰도를 확인했다(`credible-papers/_NOTES.md`, `bigtech-papers/_NOTES.md`, `notes/paper-credibility.md`). 이해충돌이 있는 논문은 표시하고 단독 근거로 쓰지 않는다. 검토 기록: `notes/design-review-fable.md`, `notes/review-precommit-sessionstart.md`, `notes/readiness-review-fable.md`, `notes/readiness-review-fable-2.md`, `notes/coverage-readiness-review-opus.md`, `notes/readiness-review-main-2026-12-01.md`, `notes/readiness-review-opus-3.md`, `notes/decision-review-opus-4.md`, `notes/decision-review-fable-5.md`, `notes/compaction-threshold.md`, `notes/provider-neutral-design.md`.

## 공식 문서 (Claude Code · Claude API, 2026-11~12 기준, `official-docs/`는 2026-12-01 내려받은 사본)
| 코드 | 문서 |
|---|---|
| D1 | Best practices — `blogs/2026-11-29_claude-code-docs_best-practices.md`. 2026-12-22 다시 확인: 불분명하면 인터뷰로 SPEC.md를 쓰고 새 세션에서 구현, 새 컨텍스트에서 diff를 SPEC.md와 대조, Stop 훅 예시, 그만해도 되는 것 표. plan mode 언급 없음 — https://code.claude.com/docs/en/best-practices |
| D2 | Memory (CLAUDE.md, rules, `@` import, AGENTS.md 로드 조건, symlink 편집) — `blogs/2026-11-30_claude-code-docs_memory.md` |
| D3 | Skills (`/skill-doctor`, `disable-model-invocation`, `context: fork`, 설명 1,536자, 500줄, compaction 뒤 5,000토큰, skill-creator, `/run-skill-generator`, `/verify` 기록) — `official-docs/skills.md` |
| D4 | Settings (범위, `/config`가 쓰는 파일) — `official-docs/settings.md`, `official-docs/settings-reference.md` |
| D5 | Features overview — `blogs/2026-11-25_claude-code-docs_features-overview.md` |
| D6 | Plugins — `blogs/2026-11-25_claude-code-docs_plugins.md` |
| D7 | Hooks reference (shell form, 기본 timeout, `SessionStart`·`PreCompact`·`PostCompact`, `PostToolUse` 종료 코드 2, 출력 10,000자) — `official-docs/hooks.md` |
| D8 | Plugin evals — https://code.claude.com/docs/en/plugin-evals |
| D9 | Headless·GitHub Actions·Authentication (`--bare`, `claude setup-token`, `CLAUDE_CODE_OAUTH_TOKEN`) — `official-docs/headless.md`, `official-docs/github-actions.md`, `official-docs/authentication.md` |
| D10 | Permission modes — `official-docs/permission-modes.md` |
| D11 | Configure auto mode — `official-docs/auto-mode-config.md`, `official-docs/permissions.md` |
| D12 | Sandboxing (`allowWrite`, `allowedDomains`, `excludedCommands`, `failIfUnavailable`) — `official-docs/sandboxing.md` |
| D13 | Claude API — Compaction at a token threshold — https://platform.claude.com/docs/en/build-with-claude/compaction-threshold |
| D14 | Automate actions with hooks — `official-docs/hooks-guide.md` |
| D15 | Worktrees (`claude -w`, `worktree.baseRef`, 서브에이전트 격리, `.worktreeinclude`, `index.lock`) — `official-docs/worktrees.md` |
| D16 | `/ship`·`/steward` — `official-docs/ship-command.md`, `official-docs/ship-command-troubleshooting.md` |
| D17 | Review code locally (`/code-review`) — `official-docs/code-review-local.md` |
| D18 | `/goal` — `official-docs/goal.md` |
| D19 | Subagents (`isolation: worktree`) — `official-docs/sub-agents.md`, dynamic workflows — `official-docs/workflows.md` |
| D21 | Model config (`autoCompactWindow`, 기본 임계값 `auto` 400K, 2.1.334부터) — `official-docs/model-config.md` |
| D22 | Context window (compaction 뒤 다시 넣는 것) — `official-docs/context-window.md` |
| D23 | Costs (`/usage`, 구독 사용량) — `official-docs/costs.md` |
| D24 | Advanced setup (설치 명령, npm 패키지 `@anthropic-ai/claude-code`) — https://code.claude.com/docs/en/setup |
| D25 | Plugin manifest reference (`plugin.json` 필드) — https://code.claude.com/docs/en/plugins-reference |
| D26 | Commands (`/insights`, `/batch`) — `official-docs/commands.md` |
| D27 | Tools reference (`EnterPlanMode`, `ExitPlanMode`) — https://code.claude.com/docs/en/tools-reference |
| D28 | Prompting Claude Opus 5.6 (2026-12-21 출시 모델: 작은 부작용에도 멈춤, 느린 테스트에 오래 머묾, 노력 수준은 medium부터, 꼭 필요한 승인은 프롬프트가 아니라 앱에서 강제) — https://platform.claude.com/docs/en/build-with-claude/prompt-engineering/prompting-claude-opus-5-6 |
| D29 | Claude Opus 5.6 migration guide — https://platform.claude.com/docs/en/models/opus-5-6/migration-guide |
| D30 | Prompting best practices (단계 나열보다 목표, 순서나 완전성이 중요할 때만 번호 단계, Opus 5에서는 자기 검증 지시를 뺌). Prompting Claude Opus 5는 서브에이전트로 검증하라는 지시와 하네스의 별도 검증 단계도 빼라고 한다(https://platform.claude.com/docs/en/build-with-claude/prompt-engineering/prompting-claude-opus-5) — https://platform.claude.com/docs/en/build-with-claude/prompt-engineering/claude-prompting-best-practices |
| D31 | Agent SDK: Claude Code features (`settingSources`를 빼면 CLI와 같은 사용자·프로젝트·로컬 설정을 읽음, settings.json 훅도 실행) — https://code.claude.com/docs/en/agent-sdk/claude-code-features |
| D32 | Claude Projects (클라우드 thread는 repo의 CLAUDE.md와 skill은 읽고 훅·권한 규칙·`~/.claude`는 읽지 않음, 2026-12-25 확인) — https://code.claude.com/docs/en/claude-projects |

## Anthropic · OpenAI · Google 자료
| 코드 | 자료 |
|---|---|
| S1 | The AI-native SDLC playbook (Louis Claxton, Anthropic, 2026-08-21) — https://claude.com/resources/articles/the-ai-native-sdlc-playbook |
| S2 | Claude Academy, The AI-native SDLC playbook: Capture intent — https://academy.claude.com/courses/ai-native-sdlc-playbook/capture-intent |
| A1 | How the Claude Code team thinks about verification (Addy Osmani, 2026-11-16) — `blogs/2026-11-16_claude-dev-addy-osmani_how-claude-code-team-thinks-about-verification.md` |
| A2 | How the Claude Code team does code review (2026-10-15) — `blogs/2026-10-15_claude-dev-osmani-lunt-wang_how-claude-code-team-does-code-review.md` |
| A5 | The enterprise guide to securing coding agents (2026-11-23) — `blogs/2026-11-23_claude-com_enterprise-guide-to-securing-coding-agents.md` |
| A6 | The components of agent memory (Lance Martin, 2026-11-06) — `blogs/2026-11-06_anthropic_components-of-agent-memory.md` |
| A7 | Effective context engineering for AI agents (Anthropic, 2025-09-29) — https://www.anthropic.com/engineering/effective-context-engineering-for-ai-agents |
| A8 | Claude Cookbook — Session memory compaction (2026-01-16) — https://platform.claude.com/cookbook/misc-session-memory-compaction |
| A9 | A practical guide to shipping with Claude Code (Addy Osmani, 2026-11-24) — `blogs/2026-11-24_claude-dev-addy-osmani_practical-guide-to-shipping-with-claude-code.md` |
| A10 | Rethinking Claude Code best practices (Lydia Hallie, Claude Code 공식 블로그, 2026-12-16: Stop 훅과 `scripts/check.sh`, 종료 코드 2, 세 번 뒤 포기, 되돌릴 수 없는 명령 deny, 검사 파일 Edit deny, 작은 결정은 직접 내리기, 반복 버그를 테스트·린트·REVIEW.md로) — https://claude.dev/blog/rethinking-claude-code-best-practices/ |
| A11 | Getting the most out of Opus 5.6 (Addy Osmani, Claude Code 공식 블로그, 2026-12-21: 목표와 채점 방법을 주고 방법은 열어 둠, 스케치·스크린샷을 직접 줌, 자료끼리 안 맞는 곳을 묻기, 테스트 횟수 정하기, 요청한 일만 하기, 다른 에이전트를 그대로 따르지 않기) — https://claude.dev/blog/getting-the-most-out-of-opus-5-6/ |
| A12 | Unhobbling agent harnesses (Lance Martin, Claude Code 공식 블로그, 2026-12-08: 끝난 작업을 완료 기준으로 확인, 겹치는 검증 지시와 중간 품질 검토는 뺌, 순서나 완전성이 중요하지 않으면 단계를 적지 않음, 실패는 구체적으로 돌려보내고 재시도 횟수를 제한) — https://claude.dev/blog/unhobbling-agent-harnesses/ |
| A13 | Our PRs doubled every 45 days (Mohamed Hegazy, Claude Code 공식 블로그, 2026-12-08: 위험이 낮은 변경은 정책과 리뷰 결과로 사람 승인 없이 merge, PR Steward는 승인·merge하지 않음) — https://claude.dev/blog/our-prs-doubled-every-45-days/ |
| O1 | Inside the Codex sandbox (Michael Bolin, OpenAI, 2026-11-18) — `blogs/2026-11-18_openai-michael-bolin_inside-the-codex-sandbox.md` |
| O2 | Codex 공식 문서: Agent approvals & security, Auto-review — https://learn.chatgpt.com/docs/agent-approvals-security, https://learn.chatgpt.com/docs/sandboxing/auto-review |
| O3 | Codex compaction 프롬프트 — `repos/openai__codex` `codex-rs/prompts/templates/compact/prompt.md` |
| O4 | Codex app scheduled tasks — https://learn.chatgpt.com/docs/automations?surface=app, `notes/improvement-loop.md` |
| O5 | Codex 공식 문서: Skills (`$HOME/.agents/skills`, symlink, `agents/openai.yaml`) — `official-docs/codex-skills.txt` |
| O6 | Codex 공식 문서: Hooks (`SessionStart` `compact`, `PreCompact` stdout 무시, 출력 약 2,500토큰, `/hooks` 신뢰, `commandWindows`) — `official-docs/codex-hooks.txt` |
| O7 | Codex 공식 문서: AGENTS.md (루트→시작 폴더, 32 KiB) — `official-docs/codex-agents-md.txt` |
| O8 | Codex 공식 문서: Non-interactive (`codex exec` 기본 read-only) — `official-docs/codex-noninteractive.txt` |
| O9 | Codex 공식 문서: Windows app (기본은 Windows 네이티브 에이전트, 명령은 PowerShell에서 실행) — https://developers.openai.com/codex/app/windows |
| E1 | Testing Agent Skills Systematically with Evals (OpenAI, 2026-01-22) — https://developers.openai.com/blog/eval-skills |
| AG | Antigravity 공식 문서 요약(hooks, skills, rules, features; 원문이 아닌 요약본) — `official-docs/antigravity-docs-summary.md` |

## 그 밖의 블로그·문서
| 코드 | 글 |
|---|---|
| K1 | Are Harnesses Worth the Cost? (Naresh Jain, martinfowler.com, 2026-10-13; 측정 없이 제시한 권고) — `blogs/2026-10-13_martinfowler-naresh-jain_are-harnesses-worth-the-cost.md` |
| G1 | 하네스 수정 기록 실험 (이전 가이드 G1) — `../AI_NATIVE_CODING_AGENT_GUIDE.md` |
| G2 | Git for Windows: Symbolic links — `official-docs/gitforwindows-symbolic-links.html` |
| G3 | GitHub Actions 공식 문서: Workflow syntax(Windows에서 `shell: bash`는 Git for Windows bash), Variables(`if: vars.X == 'true'` 예시) — https://docs.github.com/en/actions/reference/workflows-and-actions/workflow-syntax, https://docs.github.com/en/actions/how-tos/write-workflows/choose-what-workflows-do/use-variables |
| G4 | Python 공식 문서: Using Python on Windows (권장 명령 `python`, `python3`는 권장하지 않음) — https://docs.python.org/3/using/windows.html |
| G5 | MSYS2: Filesystem paths (인자 경로 변환과 `MSYS2_ARG_CONV_EXCL`) — https://www.msys2.org/docs/filesystem-paths/ |
| G6 | jq 공식 다운로드(Windows: winget·scoop·choco·바이너리), Git for Windows 번들 요청 거절 이슈 #2124·#3374 — https://jqlang.org/download/ |
| G7 | Microsoft Learn: Enable Developer Mode, CreateSymbolicLinkW(`SYMBOLIC_LINK_FLAG_ALLOW_UNPRIVILEGED_CREATE`) — https://learn.microsoft.com/en-us/windows/advanced-settings/developer-mode |
| G8 | Addy Osmani, Audit your Agent files (2026-08-27) — https://addyosmani.com/blog/audit-your-agent-files/ |
| G9 | git 공식 문서: gitignore (`$GIT_COMMON_DIR/info/exclude`는 한 사용자의 작업 방식용 패턴, 모든 worktree에 적용), git-config `core.hooksPath` — https://git-scm.com/docs/gitignore, https://git-scm.com/docs/git-config |

## 빅테크 저자 논문 (`bigtech-papers/`)
| 코드 | 논문 |
|---|---|
| B1 | 2604.11088 Guardrails Beat Guidance (AWS) |
| B2 | 2610.22732 TokenEconomizer (Microsoft Research) |
| B3 | 2608.11888 Agent Skills Can Be Harmful (Microsoft Research) |
| B4 | 2608.00267 LoopsBench (Microsoft) |
| B5 | 2610.26632 When the harness decides success (Microsoft) |
| B6 | 2611.25760 Unfaithful work reports (Microsoft) |
| B7 | 2610.13668 Code review agents (Microsoft) |
| B8 | 2611.22525 When Agent Skills Go Stale (AWS) |
| B9 | Measuring agent autonomy (Anthropic 연구 보고서) |
| B10 | 2609.09233 Subagents vs Agent Skills (Microsoft Research) |
| B11 | 2604.01527 REAP (Meta) |

## 저자 신뢰도를 확인한 논문 (2026-10-01 이후, `credible-papers/`, `papers/`, `../papers/`)
| 코드 | 논문 |
|---|---|
| P1 | 2610.06193 SWE-CC 정책 준수 (SMU) |
| P2 | 2610.31778 compaction-friendly benchmarks (Tübingen: Andriushchenko, Bethge) |
| P3 | 2610.31710 Compact-Bench (USTC) |
| P4 | 2610.34938 harness-retro (Treude, Baltes) |
| P5 | 2610.18206 SWE misbehavior boundaries (NUS) |
| P6 | 2610.17616 StateHarness (Notre Dame) |
| P7 | 2611.36197 Waypoint plan review (TUM) |
| P8 | 2611.01181 Foresight-SWE (NYU·Princeton·Stanford) |
| P9 | 2610.00917 Model–harness fit (NTU) |
| P10 | 2610.22987 Allow-rule privilege escalation (NUS) |
| P11 | 2610.40753 CAPER (SMU) |
| P12 | 2611.00314 ParallACT (UT Austin) |
| P13 | 2610.10263 Dynamic concurrency in long-horizon coding (Nanjing Univ.·UIUC) — `../papers/2610.10263.md` |
| L1 | 2611.02383 지침 파일 템플릿 (Windsor) |
| L2 | 2611.04367 규칙 문구와 준수율 (NAIST) |
| L3 | 2610.11647 skill 충돌 (UNSW) |
| L4 | 2611.09802 낡은 지침 파일 (NCSU) — `../papers/` |
| L5 | 2611.04456 skill의 변화 (저장대·HKUST) |
| L6 | 2611.33480 Context health (DX, 이해충돌 있음, 단독 근거로 쓰지 않음) |
| L7 | 2611.32195 권한 응답이 정책을 바꾸는 문제 (UTS·NUS) |

## 발표 (`transcripts/`, 이전 조사 `../transcripts/`)
| 코드 | 발표 |
|---|---|
| T1 | Gui Ferreira, What Claude Code Can Do That You Haven't Tried (NDC Oslo, 2026-10-28) — `P3TCZ2xrvbo.md` |
| T2 | Lauren Tan, All Code Is Slop (Except Mine) (2026-11-14) — `O_zcc6Xl12g.md` |
| T3 | Lance Martin (Anthropic), Your Old Prompts Are Making Claude Worse (2026-11-06) — `ys6YQ2yfBpM.md` |
| T4 | Steve Yegge, Software Factories (2026-11-24) — `SRhXgeNluIk.md` |
| T5 | Ryan Carson, How One Founder Manages 20 AI Coding Agents (2026-11-09) — `BTtyguoPvBU.md` |
| T6 | Matt Pocock · Mario Zechner · Armin Ronacher (2026-11-16) — `ZBTegd8DUZM.md` |
| T7 | Legare Kerrison (IBM), Context-Aware Coding (2026-11-02) — `EkdIZXDnRK8.md` |
| T9 | Lydia Hallie (Anthropic), Rethinking Claude Code Best Practices (2026-11-11) — `../transcripts/vlfCjWuv4es.md` |
| T10 | Boris Cherny · Lex Fridman Podcast 507화 (2026-12-20) 발췌: plan mode를 쓰지 않음, 역할별 서브에이전트 파일은 낡은 방식, 단순한 방식이 대체로 이김, 다른 Claude가 리뷰·보안 검사 — https://www.youtube.com/watch?v=5jTPfN9LUtU (원장코딩의 10분 발췌본을 읽음, 원본 전체는 읽지 않음) |
| T11 | Boris Cherny X 스레드 "This is how I use Claude Code today" 1~12 (2026-12-24 KST: Projects와 클라우드, auto mode, repo마다 `verify` skill, 매주 정기 작업, 목표만 말하기, 원칙·위협 모델 문서, 리뷰·승인 자동화, 더 큰 일 맡기기) — https://x.com/bcherny/status/2135821781680509089 |
| E2 | Warp 발표의 skill 점검 루프 — `../transcripts/pz74r-4dGfQ.md` |
| E3 | Cursor 발표의 guardrail 제거 — `../transcripts/7Y4sbZgBdnc.md` |

## 공개 저장소 (`repos/`, stars 1k 이상)
| 코드 | 저장소 |
|---|---|
| R1 | t3dotgg/tstack |
| R2 | michaelshimeles/rstack |
| R3 | benjitaylor/skills |
| R4 | addyosmani/agent-skills (`planning-and-task-breakdown` 크기 표, `spec-driven-development`) |
| R5 | OthmanAdi/planning-with-files (`systemMessage` 표시, 포인터 파일 문제 #240, Git Bash 훅 지연 v3.17.0, `tests/test_skill_frontmatter_valid.py`, `skill-review.yml`) |
| R6 | Fission-AI/OpenSpec (계획·구현 일치 확인은 권고, 항목 체크, 브랜치와 change 폴더 이름, archive) |
| R7 | openai/codex |
| R8 | anthropics/claude-plugins-official (skill-creator `quick_validate.py`·`package_skill.py`, `validate-frontmatter.ts`), anthropics/claude-code, champion-kit `routines` (매달 stale guidance check) |
| R9 | affaan-m/ECC (경고 사항, `validate-skills.js`, `taste-skills.yml`), `config-gc` (약 30일 주기 설정 점검) |
| R10 | garrytan/gstack (`--host` 설치, `/codex`, `evals.yml`·`evals-periodic.yml`, "Earn Its Place"), mattpocock/skills (`/retro`, `check-frontmatter.mjs`, 수동 표시를 한 폴더에) |
| R11 | Yeachan-Heo/oh-my-claudecode (경고 사항, `sdd` 브랜치 기반 spec 폴더, `ask`, `team` worktree merge) |
| R12 | obra/superpowers (결정 ledger, `subagent-driven-development`, `writing-plans` 항목 크기, `executing-plans` 체크, `using-git-worktrees`) |
| R13 | cursor/plugins (pstack 원본, Claude Code 대응표, `principle-sequence-verifiable-units`), backnotprop/pstack (도구 중립 미러, `agents/openai.yaml`) |
| R14 | shanraisshan/claude-code-best-practice (Thariq의 세션 관리 글 사본 `tips/claude-thariq-tips-16-apr-26.md`) |
| R15 | UKGovernmentBEIS/inspect_ai (`Sample`의 `files`·`setup` 스크립트) — docs/sandboxing.qmd, docs/datasets.qmd |
| R16 | SWE-bench (`git clone` 뒤 `base_commit`으로 reset) — swebench/image_builder/docker_utils.py |
| R17 | laude-institute/terminal-bench (task별 셋업 스크립트로 git 상태 생성) — original-tasks/git-leak-recovery/challenge-setup.sh |
| R18 | typicode/husky (`index.js`가 `core.hooksPath`를 덮어씀), pre-commit (`install_uninstall.py`: `core.hooksPath`가 있으면 설치 거부), evilmartians/lefthook (`internal/command/install.go`) |
| R19 | github/spec-kit (`scripts/bash/common.sh`: `.specify`를 프로젝트 표시로 찾음, `.specify/feature.json`·`SPECIFY_FEATURE_DIRECTORY`로 지금 기능을 정함, `create_new_feature`가 번호로 브랜치를 만듦, `docs/how-to/spec-of-specs.md`의 roadmap과 slice) — https://github.com/github/spec-kit |
| R20 | awslabs/aidlc-workflows (AI-DLC: intent → units of work → bolt, `units-generation.md`, `build-and-test.md`, `bolt-<id8>_<slug>` 브랜치, session-start 훅 8KB) |
| R21 | gsd-build/get-shit-done (`.planning/ROADMAP.md`·`STATE.md`, `phase_branch_template`, `audit-milestone`, `gsd-session-state.sh`) |
| R22 | modu-ai/moai-adk (`.moai/specs/SPEC-*`, "split the SPEC", `feat/SPEC-XXX`, `session_start_compact.go`) |
| R23 | tzachbon/smart-ralph (`specs/_epics/<epic>/epic.md`, `.current-spec` 포인터, SessionStart 목표 한 줄) |
| R24 | oh-my-openagent `omo-codex` 규칙 `windows-git-bash.md` (Windows 네이티브 Codex에서 Git Bash 우선, PATH에 없으면 `C:\Program Files\Git\bin\bash.exe`, PowerShell은 Windows 전용 작업에만), openai/codex 이슈 #16717 (Windows 에이전트 셸이 PowerShell로 고정) |
| R25 | 로컬 Claude Code를 띄우는 앱 소스(2026-12-22 확인): getpaseo/paseo `packages/server/src/server/agent/providers/claude/agent.ts` (`settingSources`: user·project·local), pingdotgg/t3code `apps/server/src/orchestration-v2/Adapters/ClaudeAdapter.ts` (같음, `CLAUDE_CONFIG_DIR`가 다르면 user 제외, Stop 훅 알림 숨김), ogulcancelik/herdr `docs` integrations (`herdr integration install claude`가 Claude settings.json에 훅을 넣음) |

## 커뮤니티 (`community/`)
| 코드 | 스레드 |
|---|---|
| C1 | Ask HN: What's your current AI agentic setup? (2026-11-04, 573점) |
| C2 | Claude Code "Don't Ask Again" exposes passwords (2026-11-07, 629점) |
