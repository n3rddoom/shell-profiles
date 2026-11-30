# shell-profiles bootstrap installer for PowerShell 7+ on Windows.
#
# Usage (from pwsh):
#   irm https://raw.githubusercontent.com/n3rddoom/shell-profiles/master/install.ps1 | iex
#
# Env overrides:
#   SHPROF_INSTALL_DIR   where to clone the repo  (default: $env:LOCALAPPDATA\shell-profiles\repo)
#   SHPROF_BRANCH        branch/tag to install    (default: master)

& {
    $ErrorActionPreference = 'Stop'

    # #Requires is ignored when piped through iex, so check explicitly.
    if ($PSVersionTable.PSVersion.Major -lt 7) {
        throw "shell-profiles needs PowerShell 7+. Install it with: winget install --id Microsoft.PowerShell -e"
    }

    $repoUrl    = 'https://github.com/n3rddoom/shell-profiles.git'
    $branch     = if ($env:SHPROF_BRANCH) { $env:SHPROF_BRANCH } else { 'master' }
    $installDir = if ($env:SHPROF_INSTALL_DIR) { $env:SHPROF_INSTALL_DIR } else { Join-Path $env:LOCALAPPDATA 'shell-profiles\repo' }

    if (-not (Get-Command git -ErrorAction SilentlyContinue)) {
        Write-Host "Installing git..." -ForegroundColor Yellow
        winget install --id Git.Git -e --silent --accept-source-agreements --accept-package-agreements
        $env:Path = @(
            [Environment]::GetEnvironmentVariable('Path', 'Machine')
            [Environment]::GetEnvironmentVariable('Path', 'User')
        ) -join ';'
    }

    if (Test-Path (Join-Path $installDir '.git')) {
        Write-Host "Updating existing checkout at $installDir ($branch)..."
        git -C $installDir fetch --depth=1 origin $branch
        git -C $installDir checkout -q -B $branch FETCH_HEAD
    } else {
        Write-Host "Cloning shell-profiles ($branch) into $installDir..."
        New-Item -ItemType Directory -Path (Split-Path $installDir -Parent) -Force | Out-Null
        git clone --depth=1 --branch $branch $repoUrl $installDir
    }
    if ($LASTEXITCODE -ne 0) { throw "git failed (exit $LASTEXITCODE)" }

    # CurrentUserAllHosts covers both the console and the VS Code host.
    $profilePath = $PROFILE.CurrentUserAllHosts
    $config      = Join-Path $installDir 'powershell-profile\configs\ndpowershell-config.ps1'
    $sourceLine  = ". `"$config`""

    New-Item -ItemType Directory -Path (Split-Path $profilePath -Parent) -Force | Out-Null
    if (-not (Test-Path $profilePath) -or -not (Select-String -Path $profilePath -Pattern $sourceLine -SimpleMatch -Quiet)) {
        Add-Content -Path $profilePath -Value "`n# shell-profiles PowerShell profile`n$sourceLine"
        Write-Host "Added dot-source line to $profilePath"
    } else {
        Write-Host "$profilePath already loads ndpowershell-config.ps1"
    }

    Write-Host "Running first-time setup (Terminal-Icons, oh-my-posh, zoxide, fastfetch)..."
    . $config

    Write-Host "`nDone. Open a new PowerShell 7 window to use the profile." -ForegroundColor Green
}
