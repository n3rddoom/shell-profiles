#Requires -Version 7.0
# PowerShell 7+ Profile Configuration
# Enhanced with git, node, zoxide, and developer utilities
# PowerShell equivalent of ../../bash-profile/configs/ndbash-config.sh
#
# Install:   irm https://raw.githubusercontent.com/n3rddoom/shell-profiles/master/install.ps1 | iex
# Or dot-source this file from your pwsh $PROFILE:
#   . "C:\path\to\shell-profiles\powershell-profile\configs\ndpowershell-config.ps1"
#
# Env options:
#   NDPWSH_REPO_BASE      base dir for `repo` (default D:\Documents\Repos if present, else ~\Repos)
#   NDPWSH_NO_FASTFETCH=1 skip the startup system-info banner
#   NDPWSH_SKIP_DEPS=1    never run the dependency installer automatically

# Load once per session, even if more than one profile file dot-sources this.
if ($global:NdPwshProfileLoaded) { return }
$global:NdPwshProfileLoaded = $true

# This file is dot-sourced into the session's scope, so top-level variables
# use a _nd prefix and are removed at the end to avoid clobbering the user's.
$_ndDir      = $PSScriptRoot
$_ndRepoRoot = Split-Path (Split-Path $PSScriptRoot -Parent) -Parent

# ============================================================================
# Dependencies - installed once, tracked by a marker file
# ============================================================================

function Get-NdProfileDepsMarker { Join-Path $env:LOCALAPPDATA 'shell-profiles\deps-done' }

# Re-run with `ndpwsh-update` after a failed first run, or to pick up new deps.
function Install-NdProfileDeps {
    $failures = @()
    $marker = Get-NdProfileDepsMarker

    foreach ($module in 'Terminal-Icons') {
        if (-not (Get-Module -ListAvailable -Name $module)) {
            Write-Host "Installing module $module..." -ForegroundColor Yellow
            try { Install-Module -Name $module -Repository PSGallery -Scope CurrentUser -Force -ErrorAction Stop }
            catch { $failures += $module }
        }
    }

    $tools = [ordered]@{
        'oh-my-posh' = 'JanDeDobbeleer.OhMyPosh'
        'zoxide'     = 'ajeetdsouza.zoxide'
        'fastfetch'  = 'Fastfetch-cli.Fastfetch'
    }
    foreach ($tool in $tools.Keys) {
        if (-not (Get-Command $tool -ErrorAction SilentlyContinue)) {
            Write-Host "Installing $tool..." -ForegroundColor Yellow
            winget install --id $tools[$tool] -e --silent `
                --accept-source-agreements --accept-package-agreements
            if ($LASTEXITCODE -ne 0) { $failures += $tool }
        }
    }

    # winget updates PATH in the registry only; refresh this session so the
    # tools work immediately instead of on the next launch.
    $env:Path = @(
        [Environment]::GetEnvironmentVariable('Path', 'Machine')
        [Environment]::GetEnvironmentVariable('Path', 'User')
    ) -join ';'

    # Always write the marker so a failure doesn't retry on every launch.
    New-Item -ItemType Directory -Path (Split-Path $marker -Parent) -Force | Out-Null
    (Get-Date).ToUniversalTime().ToString('o') | Set-Content -Path $marker

    if ($failures) {
        Write-Warning "Some dependencies failed to install: $($failures -join ', '). Fix and re-run: ndpwsh-update"
    }
}
Set-Alias ndpwsh-update Install-NdProfileDeps

if (-not (Test-Path (Get-NdProfileDepsMarker)) -and -not $env:NDPWSH_SKIP_DEPS) {
    Write-Host "First run: installing shell-profile dependencies..." -ForegroundColor Yellow
    Install-NdProfileDeps
}

# ============================================================================
# Module Imports
# ============================================================================
Import-Module -Name Terminal-Icons -ErrorAction SilentlyContinue

# ============================================================================
# Prompt & Display
# ============================================================================

# Initialize Oh My Posh with the bundled theme
$_ndPoshTheme = Join-Path $_ndDir 'mbndposh.json'
if (Get-Command oh-my-posh -ErrorAction SilentlyContinue) {
    if (Test-Path $_ndPoshTheme) {
        oh-my-posh init pwsh --config $_ndPoshTheme | Invoke-Expression
    } else {
        oh-my-posh init pwsh | Invoke-Expression
    }
}

# Initialize zoxide for smart directory jumping
if (Get-Command zoxide -ErrorAction SilentlyContinue) {
    Invoke-Expression (& { (zoxide init --hook pwd powershell | Out-String) })
}

# Display system info once per session tree (child pwsh processes inherit the
# env var, so nested shells skip it).
if (-not $env:NDPWSH_NO_FASTFETCH -and -not $env:NDPWSH_FASTFETCH_SHOWN -and
    (Get-Command fastfetch -ErrorAction SilentlyContinue)) {
    $_ndFfConfig = Join-Path $_ndRepoRoot 'shared\fastfetch-config.jsonc'
    if (Test-Path $_ndFfConfig) { fastfetch --config $_ndFfConfig } else { fastfetch }
    $env:NDPWSH_FASTFETCH_SHOWN = '1'
}

# ============================================================================
# PSReadLine Configuration
# ============================================================================
# Skip when output is redirected (e.g. `pwsh -c ... > file`): PSReadLine
# rejects prediction settings without a real console.
if ((Get-Module PSReadLine) -and -not [Console]::IsOutputRedirected) {
    Set-PSReadLineOption -PredictionSource History
    Set-PSReadLineOption -PredictionViewStyle ListView
    Set-PSReadLineOption -HistorySearchCursorMovesToEnd:$false
    Set-PSReadLineKeyHandler -Key Tab -Function MenuComplete
    Set-PSReadLineKeyHandler -Key UpArrow -Function HistorySearchBackward
    Set-PSReadLineKeyHandler -Key DownArrow -Function HistorySearchForward
    Set-PSReadLineKeyHandler -Key Ctrl+d -Function DeleteCharOrExit
}

# ============================================================================
# Git Aliases & Functions
# ============================================================================
# Aliases can't carry arguments, so these are functions. Built-in aliases
# (gc = Get-Content, gl = Get-Location, gp = Get-ItemProperty) take precedence
# over functions, so remove them first.
foreach ($_ndAlias in 'gc', 'gl', 'gp') {
    if (Test-Path "Alias:$_ndAlias") { Remove-Item "Alias:$_ndAlias" -Force }
}
function g   { git @args }
function gs  { git status @args }
function gl  { git log @args }
function gp  { git push @args }
function gpl { git pull @args }
function gc  { git commit @args }
function gco { git checkout @args }
function ga  { git add @args }
function gd  { git diff @args }
function gb  { git branch @args }

# Git branch switcher with filtering
function Get-GitBranch {
    param([string]$Pattern = "")
    $branches = @(git branch --list "*$Pattern*" --format='%(refname:short)')
    if ($branches.Count -eq 1) {
        git checkout $branches[0]
    } elseif ($branches.Count -gt 1) {
        if (Get-Command fzf -ErrorAction SilentlyContinue) {
            $selected = $branches | fzf --prompt="Select branch> "
        } else {
            for ($i = 0; $i -lt $branches.Count; $i++) { Write-Host "$($i + 1)) $($branches[$i])" }
            $choice = Read-Host "Select branch"
            $selected = if ($choice -as [int] -and [int]$choice -ge 1 -and [int]$choice -le $branches.Count) {
                $branches[[int]$choice - 1]
            }
        }
        if ($selected) { git checkout $selected }
    } else {
        Write-Host "No branches found matching: $Pattern" -ForegroundColor Yellow
    }
}
Set-Alias gbb Get-GitBranch

# ============================================================================
# Directory Navigation
# ============================================================================
function which {
    param([Parameter(Mandatory)][string]$Name)
    foreach ($cmd in Get-Command $Name -ErrorAction SilentlyContinue) {
        switch ($cmd.CommandType) {
            'Application' { $cmd.Source }
            'Alias'       { "$($cmd.Name) -> $($cmd.Definition)" }
            'Function'    { "$($cmd.Name): function" }
            default       { "$($cmd.Name): $($cmd.CommandType) ($($cmd.Source))" }
        }
    }
}

function ..   { Set-Location .. }
function ...  { Set-Location ../.. }
function .... { Set-Location ../../.. }

# Quick repo navigation
function Set-RepoLocation {
    param([string]$Name)
    $repoBase = if ($env:NDPWSH_REPO_BASE) { $env:NDPWSH_REPO_BASE }
                elseif (Test-Path 'D:\Documents\Repos') { 'D:\Documents\Repos' }
                else { Join-Path $HOME 'Repos' }
    if ($Name) {
        $path = Join-Path $repoBase $Name
        if (Test-Path $path -PathType Container) { Set-Location $path }
        else { Write-Host "Repo not found: $Name" -ForegroundColor Red }
    } else {
        Set-Location $repoBase
        Get-ChildItem -Directory | Select-Object Name
    }
}
Set-Alias repo Set-RepoLocation

# ============================================================================
# Node.js & npm Utilities
# ============================================================================

# Display npm scripts from package.json
function Get-NpmScripts {
    if (Test-Path package.json) {
        $pkg = Get-Content package.json -Raw | ConvertFrom-Json
        $pkg.scripts | Format-List
    } else {
        Write-Host "No package.json found" -ForegroundColor Yellow
    }
}
Set-Alias npm-scripts Get-NpmScripts

# Quick npm run
function Invoke-NpmRun {
    param([string]$Script)
    if ($Script) { npm run $Script } else { npm run }
}
Set-Alias nr Invoke-NpmRun

# ============================================================================
# General Utilities
# ============================================================================
# ll/la include hidden items, matching bash's `ls -la` / `ls -A`.
function ll { Get-ChildItem -Force @args }
function la { Get-ChildItem -Force -Name @args }
Set-Alias -Name c -Value Clear-Host

# Create and enter new directory
function New-DirectoryAndEnter {
    param([Parameter(Mandatory)][string]$Path)
    New-Item -ItemType Directory -Path $Path -Force | Out-Null
    Set-Location $Path
}
Set-Alias mkcd New-DirectoryAndEnter

# Filestamp command (Unix touch)
function Set-FileTimestamp {
    param([Parameter(Mandatory)][string]$Path)
    if (Test-Path -Path $Path) {
        (Get-Item -Path $Path).LastWriteTime = Get-Date
    } else {
        New-Item -ItemType File -Path $Path | Out-Null
    }
}
Set-Alias filestamp Set-FileTimestamp

# Search command history (PSReadLine's persistent history, like bash's `history`)
function Find-CommandHistory {
    param([Parameter(Mandatory)][string]$Query)
    $historyFile = (Get-PSReadLineOption).HistorySavePath
    if (Test-Path $historyFile) {
        Select-String -Path $historyFile -Pattern $Query -SimpleMatch |
            Select-Object -Last 20 -ExpandProperty Line
    }
}
Set-Alias history-search Find-CommandHistory

# Open current directory in VS Code
function Invoke-VsCode { code . }
Set-Alias code-here Invoke-VsCode

Remove-Variable _ndDir, _ndRepoRoot, _ndPoshTheme, _ndFfConfig, _ndAlias -ErrorAction SilentlyContinue

Write-Host "✓ Profile loaded successfully" -ForegroundColor Green
