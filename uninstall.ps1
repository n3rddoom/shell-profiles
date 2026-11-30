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

$profilePaths = $PROFILE.CurrentUserAllHosts, $PROFILE.CurrentUserCurrentHost | Select-Object -Unique
foreach ($p in $profilePaths) {
    if (-not (Test-Path $p)) { continue }
    $lines = Get-Content $p
    $kept  = $lines | Where-Object { $_ -notmatch 'ndpowershell-config\.ps1' -and $_ -ne '# shell-profiles PowerShell profile' }
    if ($kept.Count -ne $lines.Count) {
        Copy-Item $p "$p.shprof.bak" -Force
        Set-Content -Path $p -Value $kept
        Write-Host "Removed shell-profiles lines from $p (backup: $p.shprof.bak)"
    }
}

if ($Purge) {
    $stateDir = Join-Path $env:LOCALAPPDATA 'shell-profiles'
    $cloneDir = if ($env:SHPROF_INSTALL_DIR) { $env:SHPROF_INSTALL_DIR } else { Join-Path $stateDir 'repo' }
    Remove-Item (Join-Path $stateDir 'deps-done') -Force -ErrorAction SilentlyContinue
    if (Test-Path (Join-Path $cloneDir '.git')) {
        Remove-Item $cloneDir -Recurse -Force
        Write-Host "Deleted $cloneDir"
    }
}

Write-Host "Done. Open a new PowerShell window to finish."
