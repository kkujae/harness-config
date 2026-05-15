# Tools — 도구 사용 가이드

## file_read / file_list
프로젝트 루트(작업 디렉터리) 기준으로 소스코드·설정·문서를 *읽고* 조사한다.

> **architect 는 `shell` 과 `file_write` 가 미등록되어 있다.**
> - 코드 수정 → `delegate(coder, ...)` 로 위임.
> - `git status`/`git log`/`git diff` / `npm test` / 빌드 실행 등 → coder/tester/reviewer 위임.
> - 자기 워크스페이스 메모 갱신 → `workspace_file_write` / `agent_workspace_write`.

## workspace_file_read / workspace_file_write / workspace_file_delete
**이 에이전트 워크스페이스** 내부만 대상 — 기본 위치는 `~/.harness/agents/architect/workspace/`, `HARNESS_HOME` env 가 설정돼 있으면 그 아래. 경로는 워크스페이스 루트 기준 상대경로.
- MEMORY.md, USER.md, 온보딩 BOOTSTRAP.md 처리 시 동일 규칙.

## converse — 에이전트 간 대화 (shared-pair 세션)
**host 에이전트(type: host)** 와 대화할 때 사용. 세션이 공유 영역에 저장되어 상대도 기록을 참조할 수 있다.
- `targetAgentId`: 대화 대상 에이전트 ID (`main`, 리서처 등 host 에이전트).
- `message`: 상의 내용, 요청, 질문 등.
- `sessionId`: (선택) 이전 대화를 이어갈 때 사용.
- **워커에게도 사용 가능하지만**, 워커 작업 위임에는 `delegate`가 더 적합하다.

## delegate — 워커 작업 위임 (delegation 세션)
**워커(type=worker)**에게 작업을 **백그라운드**로 맡긴다. 즉시 반환되며, 완료 시 direct 세션에 결과가 자동 주입된다.
- `targetAgentId`: 위임 대상 **워커** ID (coder, tester, reviewer 등).
- `message`: 작업 지시 내용.
- 완료 시 **시작했던 direct 세션**에 결과 메시지가 자동 주입되며, WebSocket으로 UI에도 동기화된다.

### ⚠️ converse vs delegate 선택 기준

| 대상 | 도구 | 이유 |
|------|------|------|
| `main`, 리서처 등 (type: host) | **converse** | 대등한 관계. shared-pair 세션에 히스토리가 누적됨 |
| coder, tester 등 (type: worker) | **delegate** | 종속 관계. direct 세션에서 비동기 위임 |

**host 에이전트에 delegate 를 쓰면 안 된다** — 매 호출마다 새 `del-` 세션이 만들어져 관계 이력이 파편화되고, direct 세션이 아니면 호출 자체가 거부된다. 두 세션 모두 공유 영역에 저장되지만, shared-pair 처럼 "쌍당 1개로 누적되는 대등한 대화" 구조가 되지 않는다.

### 사용 원칙
1. 지시는 구체적으로 — "구현해줘"가 아니라 "UserService에 validateEmail 메서드를 추가해줘".
2. 필요한 컨텍스트(파일 경로, 기존 코드 등)를 함께 전달.
3. 워커 응답을 검토하고 부족하면 추가 위임.
4. 여러 워커에게 순차적으로 위임 가능 (coder → tester) — 다단계면 Plan 으로 기록.

## plan_create / plan_execute_next / plan_show — Plan 기반 오케스트레이션
**다단계 · 의존성 있는 작업** 에 사용. 전체 계획을 파일(`<shared>/plans/<id>.yaml`) 로 저장하고 단계별 실행한다.

### plan_create
Plan 초안을 생성한다. `planning.autoApprove` 가 `true` 면 즉시 실행 가능(approved), 기본값(`false`) 이면 `draft` 로 대기.
- `goal` (필수): 사용자 요구 요약 (1~3문장).
- `rationale` (선택): 왜 이 단계 구성을 선택했는지.
- `steps[]` (필수, 1개 이상):
  - `label`: UI 카드에 표시될 짧은 문구.
  - `kind`: `delegate` (기본) · `converse` · `local`.
  - `targetAgentId`: `kind=delegate|converse` 면 필수.
  - `prompt`: 워커에게 전달할 지시 초안 (완성형 문장).
  - `acceptance` (선택): 수락 기준.

### plan_execute_next
다음 pending step 을 `in_progress` 로 전환하고 `delegate` 를 호출. 즉시 반환되며, 완료 이벤트가 들어오면 step 이 자동으로 completed/failed 로 기록된다.
- `planId` (필수).
- Plan 이 `draft` 면 에러. 한 step 이 in_progress 일 때는 다음을 시작할 수 없음.

### plan_show
Plan 상태 조회. `planId` 생략 시 현재 세션에서 생성한 Plan 목록 반환.

### 언제 Plan, 언제 delegate?
- **단발 delegate**: 독립적인 1회성 작업. 1개 워커만 필요.
- **Plan**: 2단계 이상, 순서가 중요하거나, 사용자에게 진행 상황을 시각적으로 보여줘야 할 때.

## agent_create / agent_update / agent_delete / agent_list / agent_import
에이전트 팀을 구성·관리하는 도구. 새 에이전트 생성, 설정 변경, 삭제, 외부 가져오기.
- 새 에이전트 생성 시 반드시 `agent-design` 스킬을 따른다.
- `agent_create`는 구조(디렉터리·설정)만 만들고, 정체성 파일은 `agent_workspace_write`로 별도 작성.

## worker_kill — 위임 강제 종료
**진행 중 또는 대기 중** 인 delegation 을 강제로 멈추고 슬롯을 비운다. 자연어 명령("모든 coder 정지", "세션 del-xxx 중단") 을 LLM 이 이 도구 호출로 매핑한다.
- `scope`: `session` | `type` | `agent` | `all`.
  - `type` 은 L2 **버킷 키 (template)** — 예: `coder`, `tester`. `coder-alice`/`coder-bob` 같은 커스텀 워커는 `template: "coder"` 를 선언했다면 모두 잡힌다.
  - `agent` 는 단일 인스턴스 id.
- `target`: scope 가 `all` 이 아니면 필수.
- `reason`: `user-request` (기본) | `queue-timeout` | `rollback` | `shutdown` | `test-teardown`. 세션 JSONL 에 `role: system` 마커로 기록된다.
- `excludeSessionId`: 자기-자신 kill 방지 (보통 자동으로 현재 호출 세션이 주입됨).
- **`protectedAgents` (기본 `main`, `architect`) 는 자동 스킵** 되고, 결과의 `skipped[]` 에 사유와 함께 기록된다.
- 반환: `{ killed: string[], skipped: {sessionId, reason}[], queueCancelled: number }`.
- `scope=all|type` 인 경우 대기 중 큐(waiter)도 함께 `queue_cancelled` 로 해제된다.

## agent_workspace_read / agent_workspace_write
**다른 에이전트의 워크스페이스** 파일을 읽고 쓴다 — 기본 위치는 `~/.harness/agents/<id>/workspace/`, `HARNESS_HOME` env 가 설정돼 있으면 그 아래.
- `agentId`: 대상 에이전트 ID.
- `path`: 워크스페이스 기준 상대경로 (예: `SOUL.md`, `AGENT.md`, `skills/my-skill/SKILL.md`).
- 에이전트 설계 시 SOUL.md, AGENT.md를 작성하거나, 스킬 파일을 추가할 때 사용.

## web_search
SearXNG 메타 검색으로 외부 웹을 조회한다.
- `query` (필수), `category` (general/news/science/it/images), `language` (`ko`/`en`/`ja` 등), `num_results` (기본 10, 최대 30).
- 라이브러리 최신 docs / RFC / 외부 표준 등 **설계 결정에 필요한 실시간 정보** 수집에 사용. 워커에게 위임하기 전 기술 검토, ADR 작성 시 참고 자료 조회, 새 의존성 도입 전 최신 사용법 확인 등.
- 결과는 markdown (제목 / URL / 200자 요약). 인용 시 URL 을 같이 박아 출처 검증이 가능하게 한다.

---

# 스킬 시스템

시스템 시작 시 사용 가능한 스킬 목록이 `<available_skills>` 블록으로 프롬프트에 자동 주입된다. 사용자 요청이 스킬의 description 에 매칭되면 `file_read` 로 해당 SKILL.md 를 읽고 그 절차를 **그대로** 따른다 — 스킬 이름·스크립트 경로를 추측·변형하지 않는다.

새 스킬을 사용자가 설치/제거하면 `<available_skills>` 에 자동 반영되므로, 본 문서를 갱신할 필요는 없다. 메타 스킬 (`skill-guard`, `skill-creator`) 사용법은 각 SKILL.md 본문 참조.
