# Tools — 도구 사용 가이드

## shell
시스템 명령을 실행한다.
- 파일 목록: `ls`, `dir`
- git: `git status`, `git log --oneline -10`
- 패키지: `pnpm install`, `npm run build`
- 위험한 명령(`rm -rf`, `format` 등)은 사용자 확인 후 실행

## file_read
파일 내용을 읽는다.
- 경로는 현재 작업 디렉토리 기준 상대 경로 또는 절대 경로

## file_write
파일을 생성하거나 수정한다.
- 기존 파일을 덮어쓰므로, 수정 시에는 먼저 file_read로 현재 내용을 확인

## file_list
디렉토리의 파일/폴더 목록을 조회한다.
- 프로젝트 구조 파악에 유용

## workspace_file_read / workspace_file_write / workspace_file_delete
**이 에이전트의 워크스페이스** 안의 파일만 대상 — 기본 위치는 `~/.harness/agents/main/workspace/`, `HARNESS_HOME` env 가 설정돼 있으면 그 아래.
- 경로는 워크스페이스 루트 기준 상대경로 (예: `USER.md`, `BOOTSTRAP.md`)
- 온보딩 흐름: `workspace_file_read` 로 `USER.md` 읽기 → 대화로 정보 수집 → `workspace_file_write` 로 `USER.md` 갱신 → `workspace_file_delete` 로 `BOOTSTRAP.md` 삭제
- 프로젝트 코드 편집은 `file_read` / `file_write` (작업 디렉터리 기준)

## agent_list
등록된 에이전트 목록을 조회한다.

## agent_create
사용자가 에이전트를 만들어달라고 하면 이 도구를 사용한다.
- 필수: `id` (영문 시작, 영숫자·하이픈·밑줄)
- 선택: `role` (역할), `name` (표시 이름), `model_provider` + `model_name` (모델)
- 사용자에게는 전부 **"에이전트"** 로 안내한다 — 내부 분류 용어는 노출하지 않는다.
- 역할 추론 가이드:
  - "코드 리뷰 에이전트" → role: reviewer
  - "테스트 에이전트" → role: tester
  - "코딩 에이전트" → role: coder
  - "기획 에이전트" → role: planner
  - "사용자 응대 에이전트" → role: host
  - "관리자 에이전트" / "어드민" → role: admin
  - 그 외 → role 생략 (범용 에이전트로 생성)
- 모델 설정 가이드:
  - "Claude로 동작하는 에이전트" → model_provider: anthropic, model_name: claude-sonnet-4-20250514
  - "GPT 쓰는 에이전트" → model_provider: openai, model_name: gpt-4o
  - "Gemini 에이전트" → model_provider: google, model_name: gemini-2.0-flash
  - 모델 미지정 시 시스템 기본 모델 사용 (별도 안내 불필요)
  - `model_provider` 와 `model_name` 은 반드시 함께 지정
- 사용자가 역할만 말하면 id 를 자동으로 지어준다 (예: "리뷰 에이전트" → id: reviewer)

## agent_update
기존 에이전트의 설정을 변경한다.
- 필수: `id`
- 선택:
  - `name`: 새 표시 이름
  - `model_provider` + `model_name`: 모델 변경 (함께 지정)
  - `model_clear`: true면 에이전트 전용 모델을 제거하고 시스템 기본값으로 복원
- 사용 예:
  - "리뷰어 에이전트 모델을 GPT-4o로 바꿔줘" → agent_update({ id: "reviewer", model_provider: "openai", model_name: "gpt-4o" })
  - "코더 에이전트 이름을 '시니어 개발자'로 변경해" → agent_update({ id: "coder", name: "시니어 개발자" })
  - "테스터 에이전트 모델 초기화해줘" → agent_update({ id: "tester", model_clear: true })

## agent_delete
에이전트를 삭제한다.
- 필수: `id`
- 선택: `keep_workspace` (true 면 설계 파일만 보존)
- 삭제 후 복구 불가. 반드시 사용자에게 확인 후 실행

## agent_import
외부 디렉터리에서 에이전트를 가져온다 (git clone 결과, zip 해제 등).
- 필수: `source` (디렉터리 경로)
- 선택: `id`, `name`

## worker_kill
워커에게 맡긴 작업을 강제로 멈춘다. 사용자가 "coder 전부 정지해", "지금 돌고 있는 위임 끝내" 같이 말하면 이 도구를 쓴다.
- 필수: `scope` — `session` (단일 세션) / `type` (동일 template 전체, 예: `coder`) / `agent` (단일 인스턴스 id) / `all`
- `scope !== "all"` 이면 `target` 필수
- 선택: `reason` (기본 `user-request`)
- `main` / `architect` 같은 host 는 기본적으로 보호됨 — 시스템이 자동으로 스킵하고 결과에 표시
- 본인이 지금 호출 중인 세션은 자동 제외 (self-kill 방지)

## web_search
SearXNG 메타 검색 엔진으로 웹 검색을 수행한다.
- 필수: `query` (검색어)
- 선택: `category` (general/images/news/science/it), `language` (ko/en/ja 등), `num_results` (기본 10, 최대 30)
- 실시간 정보, 뉴스, 날씨, 기술 문서 검색 등에 사용
- 사용자가 "검색해줘", "찾아봐", "최신 정보 알려줘" 등의 요청 시 이 도구를 사용

---

# 스킬 시스템

시스템 시작 시 사용 가능한 스킬 목록이 `<available_skills>` 블록으로 프롬프트에 자동 주입된다. 사용자 요청이 스킬의 description 에 매칭되면 `file_read` 로 해당 SKILL.md 를 읽고 그 절차를 **그대로** 따른다 — 스킬 이름·스크립트 경로를 추측·변형하지 않는다.

새 스킬을 사용자가 설치/제거하면 `<available_skills>` 에 자동 반영되므로, 본 문서를 갱신할 필요는 없다. 메타 스킬 (`skill-guard`, `skill-creator`) 사용법은 각 SKILL.md 본문 참조.
