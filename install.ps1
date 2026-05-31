$ErrorActionPreference = "Stop"
[Console]::OutputEncoding = [System.Text.UTF8Encoding]::new()

$toolPath = Join-Path $PSScriptRoot "git-helper.ps1"
if (-not (Test-Path $toolPath)) {
    throw "git-helper.ps1 was not found: $toolPath"
}

$profilePath = $PROFILE.CurrentUserAllHosts
$profileDir = Split-Path -Parent $profilePath
if (-not (Test-Path $profileDir)) {
    New-Item -ItemType Directory -Force -Path $profileDir | Out-Null
}

if (-not (Test-Path $profilePath)) {
    New-Item -ItemType File -Force -Path $profilePath | Out-Null
}

$profileContent = Get-Content -Raw -Encoding UTF8 $profilePath
$markerStart = "# >>> git-submit-helper >>>"
$markerEnd = "# <<< git-submit-helper <<<"
$escapedToolPath = $toolPath.Replace("'", "''")
$block = @"
$markerStart
function git-helper {
    & '$escapedToolPath' @args
}
$markerEnd
"@

if ($profileContent -match [regex]::Escape($markerStart)) {
    $pattern = "(?s)" + [regex]::Escape($markerStart) + ".*?" + [regex]::Escape($markerEnd)
    $profileContent = [regex]::Replace($profileContent, $pattern, [System.Text.RegularExpressions.MatchEvaluator]{ param($m) $block })
} else {
    if (-not [string]::IsNullOrWhiteSpace($profileContent)) {
        $profileContent = $profileContent.TrimEnd() + "`r`n`r`n"
    }
    $profileContent += $block + "`r`n"
}

Set-Content -Encoding UTF8 -Path $profilePath -Value $profileContent

Write-Host "git-helper command installed." -ForegroundColor Green
Write-Host "Profile: $profilePath"
Write-Host ""
Write-Host "Restart PowerShell, then run this command in any Git project:"
Write-Host "git-helper" -ForegroundColor Cyan
Write-Host ""
Write-Host "For the current window, reload the profile first:"
Write-Host ". '$profilePath'" -ForegroundColor Cyan
