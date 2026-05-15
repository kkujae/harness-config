# Harness Config Backup

Harness 에이전트 설정 및 학습 내용 백업 저장소.

## 복원 방법

1. 이 repo를 clone
2. `config.yaml`을 `~/.harness/config.yaml`로 복사
3. `agents/` 폴더의 각 파일을 `~/.harness/agents/<agent>/workspace/`로 복사

## 백업 항목

- `config.yaml` — 에이전트/모델 설정
- `agents/<name>/MEMORY.md` — 에이전트별 학습 내용
- `agents/<name>/SOUL.md` — 행동 원칙
- `agents/<name>/USER.md` — 사용자 정보
- `agents/<name>/IDENTITY.md` — 에이전트 정체성

## 백업 실행

PowerShell에서:
```powershell
cd ~/.harness/backup
.\backup.ps1
```
