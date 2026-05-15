# Harness 설정 백업 스크립트
# 사용법: .\backup.ps1

$HARNESS_HOME = "$env:USERPROFILE\.harness"
$BACKUP_DIR = "$HARNESS_HOME\backup"

Write-Host "=== Harness 설정 백업 시작 ===" -ForegroundColor Cyan

# 1. config.yaml 백업
Copy-Item "$HARNESS_HOME\config.yaml" "$BACKUP_DIR\config.yaml" -Force
Write-Host "✅ config.yaml 백업 완료"

# 2. 각 에이전트 workspace 파일 백업
$AGENTS = @("architect", "main", "coder", "reviewer", "tester", "spec-agent", "ui-planner", "edu-planner", "edu-writer", "academy-ops", "padlet-analyst")
$FILES = @("MEMORY.md", "SOUL.md", "USER.md", "IDENTITY.md", "AGENTS.md", "TOOLS.md")

foreach ($agent in $AGENTS) {
    $agentWorkspace = "$HARNESS_HOME\agents\$agent\workspace"
    $agentBackup = "$BACKUP_DIR\agents\$agent"
    
    if (Test-Path $agentWorkspace) {
        New-Item -ItemType Directory -Path $agentBackup -Force | Out-Null
        foreach ($file in $FILES) {
            $src = "$agentWorkspace\$file"
            if (Test-Path $src) {
                Copy-Item $src "$agentBackup\$file" -Force
                Write-Host "✅ $agent/$file 백업 완료"
            }
        }
    }
}

Write-Host ""
Write-Host "=== 백업 완료! Git push 시작 ===" -ForegroundColor Cyan

# 3. Git commit & push
Set-Location $BACKUP_DIR
git add .
$date = Get-Date -Format "yyyy-MM-dd HH:mm"
git commit -m "backup: $date"
git push origin main

Write-Host "✅ GitHub push 완료!" -ForegroundColor Green
Write-Host "🔗 https://github.com/kkujae/harness-config" -ForegroundColor Yellow
