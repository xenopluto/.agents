#Requires -Version 5.1
<#
  Reverses everything install.ps1 did, using .install-state.json as the
  record of what was created. Restores any backups it made along the way.
#>

$ErrorActionPreference = 'Stop'

$RepoRoot = $PSScriptRoot
$StateFile = Join-Path $RepoRoot '.install-state.json'
$ImportLine = '@~/.agents/AGENTS.md'

if (-not (Test-Path -LiteralPath $StateFile)) {
    Write-Host "No .install-state.json found at $StateFile - nothing to uninstall."
    exit 0
}

$state = Get-Content -LiteralPath $StateFile -Raw | ConvertFrom-Json
$actions = @($state.actions)
[array]::Reverse($actions)

function Remove-DirLink($path) {
    try {
        [System.IO.Directory]::Delete($path, $false)
    } catch {
        Remove-Item -LiteralPath $path -Force -Recurse -ErrorAction SilentlyContinue
    }
}

foreach ($action in $actions) {
    if ($action.preexisting) {
        Write-Host "  [skip] $($action.path) was already present before install - leaving it alone"
        continue
    }

    switch ($action.type) {
        'claude-skill-link' {
            if (Test-Path -LiteralPath $action.path) {
                Remove-DirLink $action.path
                Write-Host "  [removed] $($action.path)"
            }
        }
        'claude-md-import' {
            if (Test-Path -LiteralPath $action.path) {
                $content = Get-Content -LiteralPath $action.path -Raw
                $stripped = $content -replace [regex]::Escape($ImportLine), ''
                $stripped = $stripped -replace '^(\r?\n)+', ''
                if ([string]::IsNullOrWhiteSpace($stripped)) {
                    Remove-Item -LiteralPath $action.path -Force
                    Write-Host "  [removed] $($action.path)"
                } else {
                    Set-Content -LiteralPath $action.path -Value $stripped -Encoding utf8
                    Write-Host "  [updated] $($action.path) (import line removed)"
                }
            }
        }
        'rule-file' {
            if (Test-Path -LiteralPath $action.path) {
                Remove-Item -LiteralPath $action.path -Force
            }
            if ($action.backup) {
                Move-Item -LiteralPath $action.backup -Destination $action.path -Force
                Write-Host "  [restored] $($action.path) from backup"
            } else {
                Write-Host "  [removed] $($action.path)"
            }
        }
    }
}

Remove-Item -LiteralPath $StateFile -Force
Write-Host "`nUninstall complete. $StateFile removed."
