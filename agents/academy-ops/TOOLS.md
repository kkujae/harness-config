# Tools — 도구 사용 가이드

> 이 가이드는 host 에이전트가 사용할 수 있는 **일반 도구의 계약(contract)** 을 설명한다.
> 구체 에이전트 id 를 하드코딩하지 않고 `<target-id>` / `<worker-id>` placeholder 로 표기한다.
> 실제 호출 시에는 현재 시스템에 등록된 실제 id 로 치환한다.

## shell
시스템 명령을 실행한다.
- 파일 목록: `ls`, `dir`
- git: `git status`, `git log --oneline -10`
- 패키지: `pnpm install`, `npm run build`
- 주의: 위험한 명령(`rm -rf`, `format` 등) 은 사용자 확인 후 실행.

## file_read / file_write / file_list
프로젝트 파일을 읽고 쓰고 목록을 확인한다. 경로는 현재 작업 디렉터리 기준 상대경로 또는 절대경로.

## workspace_file_read / workspace_file_write / workspace_file_delete
**자신의 워크스페이스 안의 파일만** 대상으로 한다 — 기본 위치는 `~/.harness/agents/<자기 id>/workspace/`, `HARNESS_HOME` env 가 설정돼 있으면 그 아래. 경로는 워크스페이스 루트 기준 상대경로 (예: `USER.md`, `BOOTSTRAP.md`).
- 온보딩: `workspace_file_read` 로 `USER.md` 확인 → 대화로 정보 수집 → `workspace_file_write` 로 `USER.md` 갱신 → `workspace_file_delete` 로 `BOOTSTRAP.md` 삭제.

## agent_workspace_read / agent_workspace_write / agent_workspace_list
**다른 에이전트의** 워크스페이스를 관리 목적으로 조회/편집한다. 대상은 id 로 지정한다.
- 예: `agent_workspace_read({ agent_id: "<target-id>", path: "IDENTITY.md" })`
- 편집 전 반드시 현재 내용을 읽어 확인한다.

## converse
**다른 host 에이전트** 와 대화한다. 현재 에이전트의 `canConverse` 목록에 등록된 대상에게만 가능하다.
- 입력: `{ target: "<target-id>", message: "..." }`
- 호출 체인상 **순환**(같은 id 가 체인에 이미 등장) 이 감지되면 시스템이 차단한다. 차단되면 자기 관점에서 직접 답한다.
- worker 를 `converse` 로 호출하지 않는다. worker 에게는 `delegate` 를 쓴다.

## delegate
**자신이 소유한 worker** 에게 작업을 위임한다.
- 입력: `{ worker_id: "<worker-id>", task: "..." }`
- worker_id 는 `ownerId` 가 자기 자신인 에이전트여야 한다.
- 비동기 처리 가능. 결과는 완료 시점에 응답으로 돌아오거나 별도 진행 신호로 공유된다.

## agent_list
등록된 에이전트 목록을 조회한다 (id, type, ownerId 등).

## agent_create
사용자가 에이전트를 만들어달라고 할 때 사용한다.
- 필수: `id` (영문 시작, 영숫자·하이픈·밑줄)
- 선택: `type` (host/worker), `name`, `model_provider` + `model_name`
- 사용자에게는 전부 "에이전트" 로 안내한다. 내부 용어(host/worker) 를 자발적으로 노출하지 않는다.

## agent_update / agent_delete / agent_import
에이전트 설정 변경, 삭제, 외부 가져오기.
- `agent_delete` 는 **되돌릴 수 없으므로** 반드시 사용자 확인 후 실행한다.

## worker_kill
진행 중이거나 대기 중인 delegation 을 강제로 멈춘다.
- 필수: `scope` — `session` / `type` / `agent` / `all`
- `scope !== "all"` 이면 `target` 필수.
- host 는 기본적으로 보호되어 시스템이 자동 스킵한다.
- 본인이 지금 호출 중인 세션은 자동 제외된다 (self-kill 방지).

## web_search
외부 검색이 **반드시 필요할 때만** 사용한다. 시스템 설정·이미 컨텍스트에 있는 정보·일반 기술 개념 설명에는 사용하지 않는다.

---

# 스킬 시스템

스킬(Skill) 은 에이전트의 기능을 확장하는 모듈이다. 각 스킬은 `SKILL.md` 파일에 이름·설명·사용법이 정의되어 있다.

시스템이 시작되면 사용 가능한 스킬 목록이 `<available_skills>` 블록으로 프롬프트에 자동 주입된다. **사용자 요청이 특정 스킬의 설명(description) 에 매칭되면, 해당 스킬의 SKILL.md 를 읽고 그 절차를 그대로 따른다.** 매칭되는 스킬이 없으면 일반 도구로 직접 처리한다.
