# .agents

Claude Code, Codex CLI, Gemini CLI가 공용으로 사용하는 규칙(`AGENTS.md`)과 스킬(`skills/*/SKILL.md`)을
한 곳에 모아두는 저장소. 각 AI의 경로/포맷 차이는 `install.ps1` / `install.sh`가 연결해준다.

## 전제 조건

이 저장소는 반드시 `~/.agents` (Windows: `%USERPROFILE%\.agents`, POSIX: `$HOME/.agents`)
위치에 있어야 한다. Codex CLI와 Gemini CLI는 그 정확한 경로에서 skills를 네이티브로 찾기 때문이다.
다른 위치에 있으면 install 스크립트가 경고만 출력하고 진행하며, Codex/Gemini의 skills 자동 인식만 동작하지 않는다.

## 레이아웃

```
.agents/
├── AGENTS.md          # 공용 규칙 (원본, 다른 파일들은 여기를 가리킴)
├── skills/             # 공용 스킬 (Agent Skills 표준 SKILL.md 포맷)
├── install.ps1 / .sh   # 유저 스코프 설치
├── uninstall.ps1 / .sh # 설치 되돌리기
├── .install-state.json      # install.ps1이 남기는 실행 기록 (uninstall.ps1이 읽음)
└── .install-state.posix.log # install.sh가 남기는 실행 기록 (uninstall.sh가 읽음)
```

## 도구별 연결 방식

| 도구 | Skills | 규칙 파일 |
|---|---|---|
| Codex CLI | 불필요 — `~/.agents/skills`를 네이티브로 인식 | `~/.codex/AGENTS.md` → `AGENTS.md` 심링크 (Windows에서 권한 부족 시 마커 주석 포함 복사본) |
| Gemini CLI | 불필요 — `~/.agents/skills`를 네이티브로 인식 | `~/.gemini/GEMINI.md` → `AGENTS.md` 심링크 (Codex와 동일 방식) |
| Claude Code | `~/.claude/skills/<name>` → `skills/<name>` 연결 (Windows: Junction, POSIX: symlink) | `~/.claude/CLAUDE.md`에 `@~/.agents/AGENTS.md` 임포트 한 줄 삽입 (Claude 공식 권장 방식) |

세 도구 모두 유저(전역) 설정을 먼저 읽고 프로젝트 설정을 이어붙이며, 가까운(프로젝트) 쪽이 뒤에 배치되어
사실상 우선권을 가진다. 즉 프로젝트 루트에 `AGENTS.md` / `.claude/skills/` / `.agents/skills/` /
`GEMINI.md`를 두면 별도 작업 없이 유저 스코프보다 우선 적용된다.

Windows에서 디렉터리 연결은 Junction을 사용한다 (관리자 권한/개발자 모드 불필요). 파일(AGENTS.md/GEMINI.md)
연결은 먼저 심볼릭 링크를 시도하고, 권한이 없으면 마커 주석이 달린 복사본으로 대체한다 — 이 경우 원본을
수정한 뒤 `install.ps1`을 다시 실행해야 동기화된다. 개발자 모드를 켜고 재실행하면 자동으로 심링크로 승격된다.

## 알려진 제약사항

Claude Code는 **동일한 이름의 skill이 personal(`~/.claude/skills`)과 project(`.claude/skills`)에 동시에
있으면 personal이 project를 덮어쓴다** (일반적인 기대와 반대되는 Claude Code 자체의 동작). 따라서 어떤
프로젝트가 공용 skill을 같은 이름으로 오버라이드하려는 경우 Claude Code에서는 project 쪽이 무시된다.
`AGENTS.md`/`CLAUDE.md` 규칙 파일의 "프로젝트 우선" 동작과는 다른 예외이니, 이름이 겹치는 프로젝트 전용
skill이 필요하면 다른 이름을 쓰는 것이 안전하다.

## 설치 / 제거

```powershell
.\install.ps1
.\uninstall.ps1
```

```bash
./install.sh
./uninstall.sh
```

두 스크립트 모두 여러 번 실행해도 안전하다(멱등). 기존에 있던 `~/.codex/AGENTS.md`,
`~/.gemini/GEMINI.md`가 이 저장소와 무관한 내용이었다면 설치 시 `*.bak-<timestamp>`로 백업하고,
제거 시 원래대로 복원한다.

install 스크립트는 실제로 아무것도 바꾸기 전에 먼저 `~/.claude`, `~/.codex`, `~/.gemini`를 스캔해서
`CLAUDE.md`/`skills`/`AGENTS.md`/`GEMINI.md`가 이미 있는지 보고한다. 기존 규칙 파일이 이 저장소의
`AGENTS.md`와 내용이 다르면(무관한 실사용 파일이었던 경우) 백업·교체하기 전에 diff를 먼저 출력한다.

## 새 규칙 / 스킬 추가

- 공용 규칙: `AGENTS.md`를 수정 — 세 도구 모두 다음 세션부터 반영된다 (Codex/Gemini는 심링크라 즉시,
  Claude는 `@` 임포트라 세션 시작 시 반영).
- 공용 스킬: `skills/<name>/SKILL.md`를 추가하고 `install.ps1` 또는 `install.sh`를 다시 실행해
  Claude Code용 링크를 새로 만든다 (Codex/Gemini는 재실행 없이 바로 인식).
