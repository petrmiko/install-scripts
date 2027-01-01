#Requires -Version 5.1
param([string]$DotfilesBranch = 'main')

$ErrorActionPreference = 'Stop'
$PSNativeCommandUseErrorActionPreference = $false # Check native exit codes below.

$manifest = Join-Path $PSScriptRoot 'packages.json'
if (-not (Test-Path -LiteralPath $manifest -PathType Leaf)) {
    throw 'Download windows/packages.json alongside install.ps1 before running the installer.'
}

$bootstrap = $PSVersionTable.PSVersion.Major -eq 5
if ($PSVersionTable.PSVersion.Major -eq 6) { throw 'Upgrade pwsh to PowerShell 7 before continuing.' }
$options = '--no-upgrade', '--accept-source-agreements', '--accept-package-agreements'
if ($bootstrap) {
    winget install --source winget --id Microsoft.PowerShell --exact @options
    # WinGet returns PACKAGE_ALREADY_INSTALLED for --no-upgrade.
    if ($LASTEXITCODE -notin 0, 0x8A150061) { throw "PowerShell installation failed ($LASTEXITCODE)" }
} else {
    winget import --import-file $manifest @options
    if ($LASTEXITCODE -ne 0) { throw "WinGet import failed ($LASTEXITCODE)" }
}

# Pick up newly installed executables without restarting the terminal.
foreach ($scope in 'Machine', 'User') {
    foreach ($dir in [Environment]::GetEnvironmentVariable('Path', $scope) -split ';') {
        if ($dir -and $dir -notin ($env:Path -split ';')) { $env:Path += ";$dir" }
    }
}

# Windows PowerShell 5.1 has a separate profile. Only configure the PowerShell 7 console.
if ($bootstrap) {
    pwsh.exe -NoProfile -File $PSCommandPath -DotfilesBranch $DotfilesBranch
    if ($LASTEXITCODE -ne 0) { throw "PowerShell 7 setup failed ($LASTEXITCODE)." }
    return
}

$sourceDir = chezmoi execute-template '{{ .chezmoi.workingTree }}'
if ($LASTEXITCODE -ne 0) { throw 'Cannot determine the chezmoi working tree.' }
if (Test-Path -LiteralPath (Join-Path $sourceDir '.git')) {
    $branch = git -C $sourceDir branch --show-current
    if ($LASTEXITCODE -ne 0 -or $branch -cne $DotfilesBranch) {
        throw "Expected branch '$DotfilesBranch' in $sourceDir. Check the existing checkout before retrying."
    }
    chezmoi update --less-interactive
} else {
    chezmoi init --apply --less-interactive --branch $DotfilesBranch https://github.com/petrmiko/dotfiles.git
}
if ($LASTEXITCODE -ne 0) { throw 'Could not apply dotfiles.' }

# Documents can be redirected to OneDrive, a VM share or another drive outside HOME.
$managed = Join-Path $HOME 'Documents/PowerShell/Microsoft.PowerShell_profile.ps1'
$target = $PROFILE.CurrentUserCurrentHost
if (-not (Test-Path -LiteralPath $managed -PathType Leaf)) {
    throw "Missing managed profile: $managed. Check the dotfiles branch and chezmoi diff."
}
function Resolve-RealPath([string]$Path) {
    $full = [IO.Path]::GetFullPath($Path)
    $current = [IO.Path]::GetPathRoot($full)
    foreach ($part in [IO.Path]::GetRelativePath($current, $full) -split '[\\/]') {
        if (-not $part) { continue }
        $current = Join-Path $current $part
        $item = Get-Item -Force -LiteralPath $current -ErrorAction Stop
        if ($item.LinkType) { $current = $item.ResolveLinkTarget($true).FullName }
    }
    return $current
}
if ($target -ne $managed) {
    try { $sameFile = (Resolve-RealPath $target) -eq (Resolve-RealPath $managed) } catch { $sameFile = $false }
    if ($sameFile) {
        Write-Host 'PowerShell profile is already configured.'
        return
    }
    $loader = '. "$HOME/Documents/PowerShell/Microsoft.PowerShell_profile.ps1"'
    if (Test-Path -LiteralPath $target) {
        if (([IO.File]::ReadAllText($target)).TrimEnd() -ceq $loader) {
            Write-Host 'PowerShell profile is already configured.'
            return
        }
        if ((Read-Host "Back up $target and replace it with a loader for $managed? [y/N]") -notin 'y', 'yes') {
            Write-Warning "Profile unchanged. To load the managed settings, add this line to ${target}: $loader"
            return
        }
        $backup = "$target.$(Get-Date -Format yyyyMMddHHmmssfff).bak"
        [IO.File]::Move($target, $backup)
        Write-Host "Saved previous profile to $backup"
    }
    [IO.Directory]::CreateDirectory((Split-Path $target)) | Out-Null
    New-Item -ItemType File -Path $target -Value $loader | Out-Null
}

Write-Host 'Open PowerShell 7 (pwsh), not Windows PowerShell, to load the profile.'
