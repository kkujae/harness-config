$HARNESS = "C:\Users\kkuja\.harness"
$BACKUP = "C:\Users\kkuja\.harness\backup"
$AGENTS = @("architect","main","coder","reviewer","tester","spec-agent","ui-planner","edu-planner","edu-writer","academy-ops","padlet-analyst")
$FILES = @("MEMORY.md","SOUL.md","USER.md","IDENTITY.md","AGENTS.md","TOOLS.md")

# config.yaml 복사
Copy-Item "$HARNESS\config.yaml" "$BACKUP\config.yaml" -Force
Write-Host "config.yaml copied"

# 에이전트별 파일 복사
foreach ($agent in $AGENTS) {
    $src = "$HARNESS\agents\$agent\workspace"
    $dst = "$BACKUP\agents\$agent"
    if (Test-Path $src) {
        New-Item -ItemType Directory -Path $dst -Force | Out-Null
        foreach ($file in $FILES) {
            if (Test-Path "$src\$file") {
                Copy-Item "$src\$file" "$dst\$file" -Force
                Write-Host "Copied: $agent/$file"
            }
        }
    } else {
        Write-Host "Skipped: $agent (no workspace)"
    }
}
Write-Host "All done"
