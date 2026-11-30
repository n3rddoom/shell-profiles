#Requires -Version 7.0
# Remove the shell-profiles PowerShell profile.
#
# Usage:
#   ./uninstall.ps1          # remove the dot-source line from $PROFILE
#   ./uninstall.ps1 -Purge   # ...and delete the install marker and the default clone
#
# oh-my-posh, zoxide, fastfetch and Terminal-Icons stay installed; remove them
# with `winget uninstall` / `Uninstall-Module` if you want them gone.
param([switch]$Purge)

$removed = 0
$profilePaths = $PROFILE.CurrentUserAllHosts, $PROFILE.CurrentUserCurrentHost | Select-Object -Unique
foreach ($p in $profilePaths) {
    if (-not (Test-Path $p)) { continue }
    $lines = @(Get-Content $p)
    $kept  = @($lines | Where-Object { $_ -notmatch 'ndpowershell-config\.ps1' -and $_ -ne '# shell-profiles PowerShell profile' })
    if ($kept.Count -ne $lines.Count) {
        Copy-Item $p "$p.uninstall.bak" -Force
        Set-Content -Path $p -Value $kept
        Write-Host "Removed shell-profiles lines from $p (backup: $p.uninstall.bak)"
        $removed++
    }
    if (Test-Path "$p.shprof.bak") {
        Write-Host "Note: install.ps1 disabled an older profile loader in $p; the original is at $p.shprof.bak" -ForegroundColor Yellow
    }
}
if ($removed -eq 0) {
    Write-Host "No shell-profiles lines found in: $($profilePaths -join ', ')" -ForegroundColor Yellow
}

if ($Purge) {
    $stateDir = Join-Path $env:LOCALAPPDATA 'shell-profiles'
    $cloneDir = if ($env:SHPROF_INSTALL_DIR) { $env:SHPROF_INSTALL_DIR } else { Join-Path $stateDir 'repo' }
    if (Test-Path (Join-Path $stateDir 'deps-done')) {
        Remove-Item (Join-Path $stateDir 'deps-done') -Force
        Write-Host "Removed install marker"
    }
    if (Test-Path (Join-Path $cloneDir '.git')) {
        Set-Location $HOME   # can't delete the folder we're standing in
        Remove-Item $cloneDir -Recurse -Force
        Write-Host "Deleted $cloneDir"
    } else {
        Write-Host "No clone found at $cloneDir (set SHPROF_INSTALL_DIR if you cloned elsewhere)" -ForegroundColor Yellow
    }
}

Write-Host "Done. Open a new PowerShell window to finish."
