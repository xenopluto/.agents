#Requires -Version 5.1
<#
  Links this .agents repo into Claude Code, Codex CLI, and Gemini CLI so all
  three read the same AGENTS.md and skills/*. Safe to re-run; every action is
  recorded in .install-state.json so uninstall.ps1 can reverse it precisely.
#>

$ErrorActionPreference = 'Stop'

$RepoRoot = $PSScriptRoot
$HomeDir = $HOME
$StateFile = Join-Path $RepoRoot '.install-state.json'
$MarkerLine = '<!-- managed-by: .agents install -->'
$ImportLine = '@~/.agents/AGENTS.md'

$script:actions = @()
function Add-Action($obj) { $script:actions += $obj }

# Load the previous manifest (if any) so re-running install doesn't lose track
# of things it created earlier - without this, "already linked/imported" would
# get relabeled `preexisting` on every re-run and uninstall would then refuse
# to clean them up.
$script:prevActions = @{}
if (Test-Path -LiteralPath $StateFile) {
    try {
        $prevState = Get-Content -LiteralPath $StateFile -Raw | ConvertFrom-Json
        foreach ($pa in @($prevState.actions)) {
            if ($pa.path) { $script:prevActions[$pa.path] = $pa }
        }
    } catch {}
}

# 0. Sanity check: Codex/Gemini only auto-discover skills from ~/.agents exactly.
$expectedHome = (Join-Path $HomeDir '.agents').TrimEnd('\')
if ($RepoRoot.TrimEnd('\') -ine $expectedHome) {
    Write-Warning "This repo is at $RepoRoot, not $expectedHome. Codex CLI and Gemini CLI only auto-discover ~/.agents/skills from that exact path; move/clone the repo there for skills to work without extra linking."
}

function Show-Diff($labelA, $fileA, $labelB, $fileB) {
    $gitCmd = Get-Command git -ErrorAction SilentlyContinue
    if ($gitCmd) {
        # git writes routine warnings (e.g. CRLF notices) to stderr; with
        # $ErrorActionPreference = 'Stop' those get wrapped into a terminating
        # NativeCommandError even though git itself exits fine, so relax it
        # just for this call.
        $prevEap = $ErrorActionPreference
        $ErrorActionPreference = 'Continue'
        try {
            & git --no-pager diff --no-index --no-color -- "$fileA" "$fileB" 2>$null | ForEach-Object { Write-Host "    $_" }
        } finally {
            $ErrorActionPreference = $prevEap
        }
    } else {
        $linesA = Get-Content -LiteralPath $fileA
        $linesB = Get-Content -LiteralPath $fileB
        Compare-Object $linesA $linesB | ForEach-Object {
            $prefix = if ($_.SideIndicator -eq '<=') { "-  ($labelA)" } else { "+  ($labelB)" }
            Write-Host "    $prefix $($_.InputObject)"
        }
    }
}

# 1. Scan: report what already exists in ~/.claude, ~/.codex, ~/.gemini, ~/.agents
#    before touching anything, and print a diff for any rule file that already
#    exists with content that differs from this repo's AGENTS.md.
Write-Host "== Scan: existing installs =="
$sourceAgentsMd = Join-Path $RepoRoot 'AGENTS.md'

$claudeMdPath = Join-Path $HomeDir '.claude\CLAUDE.md'
if (Test-Path -LiteralPath $claudeMdPath) {
    $alreadyImports = (Get-Content -LiteralPath $claudeMdPath -Raw) -match [regex]::Escape($ImportLine)
    Write-Host "  [found] $claudeMdPath (import already present: $alreadyImports)"
} else {
    Write-Host "  [none] $claudeMdPath - will be created"
}

$claudeSkillsPath = Join-Path $HomeDir '.claude\skills'
if (Test-Path -LiteralPath $claudeSkillsPath) {
    $existingSkillNames = (Get-ChildItem -LiteralPath $claudeSkillsPath -Force).Name -join ', '
    Write-Host "  [found] $claudeSkillsPath (entries: $existingSkillNames)"
} else {
    Write-Host "  [none] $claudeSkillsPath - will be created"
}

function Show-RuleFileScan($toolName, $targetFile) {
    if (-not (Test-Path -LiteralPath $targetFile)) {
        Write-Host "  [none] $targetFile - will be created"
        return
    }
    $existing = Get-Item -LiteralPath $targetFile -Force
    if ($existing.LinkType -eq 'SymbolicLink' -and $existing.Target -contains $sourceAgentsMd) {
        Write-Host "  [ok] $targetFile - already linked to this repo"
        return
    }
    $firstLine = Get-Content -LiteralPath $targetFile -TotalCount 1
    if ($firstLine -eq $MarkerLine) {
        Write-Host "  [ok] $targetFile - already a managed copy from this repo"
        return
    }

    $existingContent = Get-Content -LiteralPath $targetFile -Raw
    $sourceContent = Get-Content -LiteralPath $sourceAgentsMd -Raw
    if ($existingContent -eq $sourceContent) {
        Write-Host "  [found] $targetFile - foreign file, but content is already identical; will be backed up and switched to a live link"
    } else {
        Write-Warning "  [CONFLICT] $targetFile already exists with DIFFERENT content than AGENTS.md. It will be backed up to *.bak-<timestamp> before being replaced. Diff (- existing / + repo AGENTS.md):"
        Show-Diff 'existing' $targetFile 'repo' $sourceAgentsMd
    }
}

Show-RuleFileScan 'codex' (Join-Path $HomeDir '.codex\AGENTS.md')
Show-RuleFileScan 'gemini' (Join-Path $HomeDir '.gemini\GEMINI.md')

Write-Host ""

Write-Host "== Claude Code: skills =="
$claudeSkillsDir = Join-Path $HomeDir '.claude\skills'
New-Item -ItemType Directory -Force -Path $claudeSkillsDir | Out-Null

$skillsSrcDir = Join-Path $RepoRoot 'skills'
Get-ChildItem -Path $skillsSrcDir -Directory | ForEach-Object {
    $name = $_.Name
    $target = $_.FullName
    $linkPath = Join-Path $claudeSkillsDir $name

    if (Test-Path -LiteralPath $linkPath) {
        $existing = Get-Item -LiteralPath $linkPath -Force
        if ($existing.LinkType -and $existing.Target -contains $target) {
            Write-Host "  [ok] $linkPath already linked"
            Add-Action @{ type = 'claude-skill-link'; path = $linkPath }
        } else {
            Write-Warning "  [skip] $linkPath already exists and is not a link to $target - leaving it alone"
        }
        return
    }

    New-Item -ItemType Junction -Path $linkPath -Target $target | Out-Null
    Write-Host "  [linked] $linkPath -> $target (junction)"
    Add-Action @{ type = 'claude-skill-link'; path = $linkPath }
}

Write-Host "`n== Claude Code: rules (CLAUDE.md imports AGENTS.md) =="
$claudeDir = Join-Path $HomeDir '.claude'
New-Item -ItemType Directory -Force -Path $claudeDir | Out-Null
$claudeMd = Join-Path $claudeDir 'CLAUDE.md'

if (-not (Test-Path -LiteralPath $claudeMd)) {
    Set-Content -LiteralPath $claudeMd -Value $ImportLine -Encoding utf8
    Write-Host "  [created] $claudeMd"
    Add-Action @{ type = 'claude-md-import'; path = $claudeMd; createdFile = $true }
} else {
    $content = Get-Content -LiteralPath $claudeMd -Raw
    if ($content -match [regex]::Escape($ImportLine)) {
        $prev = $script:prevActions[$claudeMd]
        if ($prev -and -not $prev.preexisting) {
            Write-Host "  [ok] $claudeMd already imports AGENTS.md"
            Add-Action @{ type = 'claude-md-import'; path = $claudeMd }
        } else {
            Write-Host "  [ok] $claudeMd already imports AGENTS.md (present before install, not managed)"
            Add-Action @{ type = 'claude-md-import'; path = $claudeMd; preexisting = $true }
        }
    } else {
        Set-Content -LiteralPath $claudeMd -Value ($ImportLine + "`n`n" + $content) -Encoding utf8
        Write-Host "  [updated] $claudeMd (added import line)"
        Add-Action @{ type = 'claude-md-import'; path = $claudeMd; lineAdded = $true }
    }
}

function Sync-RuleFile($toolName, $targetFile) {
    $sourceFile = Join-Path $RepoRoot 'AGENTS.md'
    New-Item -ItemType Directory -Force -Path (Split-Path -Parent $targetFile) | Out-Null

    $backup = $null
    if (Test-Path -LiteralPath $targetFile) {
        $existing = Get-Item -LiteralPath $targetFile -Force
        if ($existing.LinkType -eq 'SymbolicLink' -and $existing.Target -contains $sourceFile) {
            Write-Host "  [ok] $targetFile already linked"
            Add-Action @{ type = 'rule-file'; tool = $toolName; path = $targetFile }
            return
        }
        $firstLine = Get-Content -LiteralPath $targetFile -TotalCount 1
        if ($firstLine -eq $MarkerLine) {
            Remove-Item -LiteralPath $targetFile -Force
        } else {
            $backup = "$targetFile.bak-$(Get-Date -Format yyyyMMddHHmmss)"
            Move-Item -LiteralPath $targetFile -Destination $backup
            Write-Warning "  [backup] existing $targetFile -> $backup"
        }
    }

    try {
        New-Item -ItemType SymbolicLink -Path $targetFile -Target $sourceFile -ErrorAction Stop | Out-Null
        Write-Host "  [linked] $targetFile -> $sourceFile (symlink)"
        Add-Action @{ type = 'rule-file'; tool = $toolName; path = $targetFile; linkType = 'SymbolicLink'; backup = $backup }
    } catch {
        $body = $MarkerLine + "`n" + (Get-Content -LiteralPath $sourceFile -Raw)
        Set-Content -LiteralPath $targetFile -Value $body -Encoding utf8
        Write-Warning "  [copied] $targetFile (no symlink privilege - enable Developer Mode and re-run install.ps1 for live sync)"
        Add-Action @{ type = 'rule-file'; tool = $toolName; path = $targetFile; linkType = 'Copy'; backup = $backup }
    }
}

Write-Host "`n== Codex CLI: rules (~/.codex/AGENTS.md) =="
Sync-RuleFile 'codex' (Join-Path $HomeDir '.codex\AGENTS.md')

Write-Host "`n== Gemini CLI: rules (~/.gemini/GEMINI.md) =="
Sync-RuleFile 'gemini' (Join-Path $HomeDir '.gemini\GEMINI.md')

Write-Host "`n== Codex CLI / Gemini CLI: skills =="
Write-Host "  [ok] no action needed - both read $RepoRoot\skills natively when the repo lives at ~/.agents"

$state = @{ repoRoot = $RepoRoot; installedAt = (Get-Date -Format 'o'); actions = $script:actions }
$state | ConvertTo-Json -Depth 6 | Set-Content -LiteralPath $StateFile -Encoding utf8

Write-Host "`nDone. State recorded at $StateFile"
