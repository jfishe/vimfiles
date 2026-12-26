
<#PSScriptInfo

.VERSION 1.0

.GUID bc5df59d-90ff-48db-a80c-02a932457a16

.AUTHOR John D. Fisher <jdfenw@gmail.com>

.COMPANYNAME

.COPYRIGHT 2026 John D. Fisher

.TAGS

.LICENSEURI https://github.com/jfishe/vimfiles/blob/master/LICENSE

.PROJECTURI https://github.com/jfishe/vimfiles

.ICONURI

.EXTERNALMODULEDEPENDENCIES

.REQUIREDSCRIPTS

.EXTERNALSCRIPTDEPENDENCIES

.RELEASENOTES
Initial release: update submodules and vim-plug plugins past a release cooldown.

.PRIVATEDATA

#>

<#
.SYNOPSIS
    Update vimfiles submodules, vim-plug plugins and coc.nvim extensions past a
    release cooldown.
.DESCRIPTION
    Windows counterpart of update.sh. Commits younger than CooldownDays
    (default $env:COOLDOWN_DAYS, else 7) are held back. Repositories under
    github.com/jfishe/ are not held back. Changes are left uncommitted for
    review.

    Submodules: move each submodule, recursively, to the newest commit of its
    tracked branch (.gitmodules branch, else the remote HEAD) older than the
    cooldown. Replaces `git submodule update --remote`, which takes the tip.

    Plug: pin each `Plug '<repo>'` in vimfiles\vimrc to the newest commit of
    its default branch past the cooldown, in vimfiles\plug-lock.vim; update
    vimfiles\autoload\plug.vim the same way (replaces :PlugUpgrade); then run
    :PlugUpdate.

    Coc: update coc.nvim extensions. coc.nvim applies the cooldown itself, from
    min-release-age (days) in ~\.npmrc. Skipped if that is missing or shorter
    than CooldownDays; a longer one wins.
.EXAMPLE
    PS> .\Update-Vimfiles.ps1
.EXAMPLE
    PS> .\Update-Vimfiles.ps1 -Only Plug -CooldownDays 0
.EXAMPLE
    PS> .\Update-Vimfiles.ps1 -Only Coc
#>
[CmdletBinding()]
Param(
    # What to update.
    [ValidateSet('All', 'Submodules', 'Plug', 'Coc')]
    [string]
    $Only = 'All'
    ,
    # Hold back commits younger than this many days. 0 takes the newest.
    [ValidateRange(0, [int]::MaxValue)]
    [int]
    $CooldownDays = $(if ($env:COOLDOWN_DAYS) { [int]$env:COOLDOWN_DAYS } else { 7 })
)

$ErrorActionPreference = 'Stop'
Set-StrictMode -Version Latest

$ExemptRe = 'github\.com[:/]jfishe/'
$Repo = $PSScriptRoot
$Vimfiles = Join-Path $Repo 'vimfiles'
$Lock = Join-Path $Vimfiles 'plug-lock.vim'
$PlugVim = Join-Path $Vimfiles 'autoload/plug.vim'
$VimPlugUrl = 'https://github.com/junegunn/vim-plug.git'
$Before = "$CooldownDays days ago"

# Run git; throw on failure. Returns trimmed output lines.
function Invoke-Git {
    # Windows PowerShell 5.1 turns redirected stderr into errors under Stop.
    $ErrorActionPreference = 'Continue'
    $Output = & git @args 2>&1
    if ($LASTEXITCODE -ne 0) {
        throw "git $($args -join ' ') failed: $($Output | Out-String)"
    }
    $Output | ForEach-Object { "$_".Trim() } | Where-Object { $_ }
}

# Newest commit on Ref in Dir past the cooldown; the tip if Url is exempt.
function Get-CooldownRev {
    param([string] $Dir, [string] $Ref, [string] $Url)
    if ($Url -match $ExemptRe) {
        Invoke-Git -C $Dir rev-parse $Ref
    } else {
        Invoke-Git -C $Dir rev-list -1 "--before=$Before" $Ref
    }
}

function Update-Submodules {
    param([string] $Path)
    Invoke-Git -C $Path submodule update --init | Write-Verbose
    $Gitmodules = Join-Path $Path '.gitmodules'
    if (-not (Test-Path $Gitmodules)) { return }
    $Entries = & git -C $Path config -f .gitmodules --get-regexp '^submodule\..*\.path$'
    foreach ($Entry in $Entries) {
        $Key, $SubPath = $Entry -split '\s+', 2
        $Name = $Key -replace '^submodule\.', '' -replace '\.path$', ''
        $Url = Invoke-Git -C $Path config -f .gitmodules "submodule.$Name.url"
        $Branch = & git -C $Path config -f .gitmodules "submodule.$Name.branch"
        $Sm = Join-Path $Path $SubPath
        Invoke-Git -C $Sm fetch -q origin | Write-Verbose
        if ($Branch) {
            $Ref = "origin/$Branch"
        } else {
            & git -C $Sm rev-parse -q --verify origin/HEAD *> $null
            if ($LASTEXITCODE -ne 0) {
                Invoke-Git -C $Sm remote set-head origin --auto | Write-Verbose
            }
            $Ref = 'origin/HEAD'
        }
        $Target = Get-CooldownRev -Dir $Sm -Ref $Ref -Url $Url
        if ($Target) {
            Invoke-Git -C $Sm checkout -q --detach $Target | Write-Verbose
        } else {
            Write-Warning "${SubPath}: no commit older than $CooldownDays days"
        }
        Update-Submodules -Path $Sm
    }
}

# Blobless clone of Url into Tmp. Returns the path.
function New-Clone {
    param([string] $Url, [string] $Tmp)
    $Dir = Join-Path $Tmp ([IO.Path]::GetRandomFileName())
    Invoke-Git clone -q --filter=blob:none --no-checkout $Url $Dir | Write-Verbose
    $Dir
}

function Update-Plug {
    param([string] $Tmp)
    $Vimrc = Get-Content (Join-Path $Vimfiles 'vimrc')
    $Repos = $Vimrc | Select-String "^\s*Plug '([^']+)'" |
        ForEach-Object { $_.Matches[0].Groups[1].Value }
    $Pins = [ordered]@{}
    foreach ($PlugRepo in $Repos) {
        $Url = "https://github.com/$PlugRepo.git"
        if ($Url -match $ExemptRe) {
            Write-Host "    ${PlugRepo}: exempt, tracking the tip"
            continue
        }
        $Dir = New-Clone -Url $Url -Tmp $Tmp
        $Sha = Get-CooldownRev -Dir $Dir -Ref HEAD -Url $Url
        if (-not $Sha) {
            Write-Warning "${PlugRepo}: no commit older than $CooldownDays days, not pinned"
            continue
        }
        Write-Host "    ${PlugRepo}: $(Invoke-Git -C $Dir log -1 '--format=%h %cs' $Sha)"
        $Pins[$PlugRepo] = $Sha
    }

    $Lines = @(
        '" Generated by update.sh / Update-Vimfiles.ps1. Do not edit.'
        "`" Newest commit of each Plug repository at least $CooldownDays days old."
        '" Plug options per repository, read by vimrc.'
        'let g:plug_lock = {'
    )
    foreach ($Key in $Pins.Keys) {
        $Lines += "      \ '$Key': {'commit': '$($Pins[$Key])'},"
    }
    $Lines += '      \ }'
    # LF line endings, as the repository uses core.eol lf.
    [IO.File]::WriteAllText($Lock, ($Lines -join "`n") + "`n")

    $Dir = New-Clone -Url $VimPlugUrl -Tmp $Tmp
    $Sha = Get-CooldownRev -Dir $Dir -Ref HEAD -Url $VimPlugUrl
    if ($Sha) {
        Write-Host "    plug.vim: $(Invoke-Git -C $Dir log -1 '--format=%h %cs' $Sha)"
        $Content = (& git -C $Dir show "${Sha}:plug.vim") -join "`n"
        if ($LASTEXITCODE -ne 0) { throw 'git show plug.vim failed' }
        [IO.File]::WriteAllText($PlugVim, $Content + "`n")
    } else {
        Write-Warning "plug.vim: no commit older than $CooldownDays days"
    }

    # :PlugUpdate exists only when vimrc loads vim-plug (copilot on PATH).
    # Vim's exit status is not meaningful here: check the checkouts instead.
    & vim -N -u (Join-Path $Vimfiles 'vimrc') -i NONE -es `
        -c 'if exists(":PlugUpdate") | PlugUpdate --sync | endif' -c 'qa!'
    foreach ($Key in $Pins.Keys) {
        $Dir = Join-Path $Vimfiles "plugged/$(($Key -split '/')[-1])"
        if (-not (Test-Path $Dir)) { continue }
        if ((Invoke-Git -C $Dir rev-parse HEAD) -ne $Pins[$Key]) {
            Write-Warning "${Key}: not at the pinned commit; run :PlugUpdate in Vim"
        }
    }
}

function Update-Coc {
    param([string] $Tmp)
    foreach ($Name in 'node', 'npm', 'vim') {
        if (-not (Get-Command $Name -ErrorAction SilentlyContinue)) {
            Write-Host "    $Name not found, skipping coc.nvim extensions"
            return
        }
    }
    $Age = $null
    $Npmrc = Join-Path $env:USERPROFILE '.npmrc'
    if (Test-Path $Npmrc) {
        Get-Content $Npmrc | ForEach-Object {
            if ($_ -match '^\s*min-release-age\s*=\s*(\d+)\s*$') { $Age = [int]$Matches[1] }
        }
    }
    if ([int]$Age -lt $CooldownDays) {
        $Now = if ($null -eq $Age) { 'unset' } else { $Age }
        Write-Warning "skipped: ~\.npmrc needs min-release-age=$CooldownDays or more (now $Now)"
        return
    }
    Write-Host "    min-release-age in ~\.npmrc: $([int]$Age) days"

    # Vim's exit status is not meaningful here: check the report.
    $Report = Join-Path $Tmp 'coc-report'
    # :source treats backslashes as escapes in Git's Vim.
    $Script = (Join-Path $Repo 'coc-update.vim') -replace '\\', '/'
    $OldLog = $env:NVIM_COC_LOG_FILE
    $env:COC_UPDATE_REPORT = $Report
    $env:NVIM_COC_LOG_FILE = Join-Path $Tmp 'coc.log'
    try {
        $null | & vim -N -u (Join-Path $Vimfiles 'vimrc') -i NONE -es `
            -S $Script
    } finally {
        $env:COC_UPDATE_REPORT = $null
        $env:NVIM_COC_LOG_FILE = $OldLog
    }
    if (-not (Test-Path $Report)) {
        Write-Warning 'coc.nvim: no report; run :CocUpdate in Vim'
        return
    }
    $Lines = @(Get-Content $Report | Where-Object { $_ -ne 'done' })
    if (-not $Lines) { Write-Host '    no extension updates past the cooldown' }
    foreach ($Line in $Lines) {
        if ($Line -match '^ERROR: (.*)') {
            Write-Warning $Matches[1]
        } else {
            Write-Host "    $Line"
        }
    }
}

Write-Host "    Cooldown: $CooldownDays days"
$Tmp = Join-Path ([IO.Path]::GetTempPath()) ([IO.Path]::GetRandomFileName())
New-Item -ItemType Directory -Path $Tmp | Out-Null
try {
    if ($Only -in 'All', 'Submodules') {
        Write-Host '==> Updating submodules'
        Update-Submodules -Path $Repo
    }
    if ($Only -in 'All', 'Plug') {
        Write-Host '==> Pinning vim-plug plugins'
        Update-Plug -Tmp $Tmp
    }
    if ($Only -in 'All', 'Coc') {
        Write-Host '==> Updating coc.nvim extensions'
        Update-Coc -Tmp $Tmp
    }
    Write-Host '==> Generating helptags'
    & vim -N -u (Join-Path $Vimfiles 'vimrc') -i NONE -es `
        -c 'packloadall | silent! helptags ALL' -c 'qa!'
} finally {
    Remove-Item -Recurse -Force -Path $Tmp -ErrorAction SilentlyContinue
}

git -C $Repo status --short --untracked-files=normal
Write-Host "    Review the changes, then commit, e.g. git commit -am 'chore: update submodules and plugins'"
