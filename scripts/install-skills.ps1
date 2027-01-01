<#
.SYNOPSIS
  Multi-Agent Skill & Core Memory Bootstrap Utility for Windows (PowerShell).
.EXAMPLE
  .\scripts\install-skills.ps1 -List
  .\scripts\install-skills.ps1 -Agent antigravity -Bootstrap -All
  .\scripts\install-skills.ps1 -Agent antigravity -Scope project -Bootstrap
#>
[CmdletBinding()]
param(
  [ValidateSet('antigravity', 'cursor', 'claude')]
  [string]$Agent = 'antigravity',

  [string]$Skill = '',

  [switch]$All,

  [ValidateSet('global', 'project')]
  [string]$Scope = 'global',

  [switch]$Bootstrap,
  [switch]$Force,
  [switch]$List,
  [switch]$DryRun
)

$ErrorActionPreference = 'Stop'

$RepoRoot = Split-Path -Parent $PSScriptRoot
$SkillsDir = Join-Path $RepoRoot 'skills'
$TemplatesDir = Join-Path $RepoRoot 'templates'

if ($List) {
  Write-Output "Available skills in catalog ($SkillsDir):"
  Write-Output ("-" * 60)
  Get-ChildItem -Path $SkillsDir -Directory | Sort-Object Name | ForEach-Object {
    $skillMd = Join-Path $_.FullName 'SKILL.md'
    if (Test-Path $skillMd) {
      Write-Output ("  {0}" -f $_.Name)
    }
  }
  Write-Output ("-" * 60)
  exit 0
}

if ([string]::IsNullOrWhiteSpace($Skill)) {
  $All = $true
}

function Get-TargetDir {
  param([string]$TargetAgent, [string]$TargetScope)
  switch ($TargetAgent) {
    'antigravity' {
      if ($TargetScope -eq 'global') { return Join-Path $env:USERPROFILE '.gemini\config\skills' }
      return Join-Path (Get-Location) '.agents\skills'
    }
    'cursor' {
      if ($TargetScope -eq 'global') { return Join-Path $env:USERPROFILE '.cursor\skills' }
      return Join-Path (Get-Location) '.cursor\skills'
    }
    'claude' {
      if ($TargetScope -eq 'global') { return Join-Path $env:USERPROFILE '.claude\skills' }
      return Join-Path (Get-Location) '.claude\skills'
    }
  }
}

function Install-TemplateFile {
  param([string]$Src, [string]$Dest)
  $today = Get-Date -Format 'yyyy-MM-dd'
  if (-not (Test-Path $Src)) {
    Write-Warning "Template not found: $Src"
    return
  }
  if ((Test-Path $Dest) -and (-not $Force)) {
    Write-Output "  -> Preserving existing $Dest (pass -Force to overwrite)"
    return
  }
  if ($DryRun) {
    Write-Output "[DRY-RUN] Copy template: $Src -> $Dest"
    return
  }
  New-Item -ItemType Directory -Force -Path (Split-Path -Parent $Dest) | Out-Null
  $content = (Get-Content -Path $Src -Raw) -replace 'YYYY-MM-DD', $today
  Set-Content -Path $Dest -Value $content -Encoding UTF8 -NoNewline
  Write-Output "  [OK] Bootstrapped $Dest"
}

if ($Bootstrap -and (Test-Path $TemplatesDir)) {
  Write-Output "Bootstrapping core memory templates for [$Agent] (Scope: $Scope)..."
  switch ("${Agent}:${Scope}") {
    'antigravity:global' {
      Install-TemplateFile (Join-Path $TemplatesDir 'INDEX.md') (Join-Path $env:USERPROFILE '.gemini\INDEX.md')
      Install-TemplateFile (Join-Path $TemplatesDir 'GEMINI.md') (Join-Path $env:USERPROFILE '.gemini\GEMINI.md')
      Install-TemplateFile (Join-Path $TemplatesDir 'secrets-setup.md') (Join-Path $env:USERPROFILE '.gemini\secrets-setup.md')
    }
    'antigravity:project' {
      Install-TemplateFile (Join-Path $TemplatesDir 'AGENTS.md') (Join-Path (Get-Location) '.agents\AGENTS.md')
    }
    'claude:global' {
      Install-TemplateFile (Join-Path $TemplatesDir 'GEMINI.md') (Join-Path $env:USERPROFILE '.claude\CLAUDE.md')
      Install-TemplateFile (Join-Path $TemplatesDir 'secrets-setup.md') (Join-Path $env:USERPROFILE '.claude\secrets-setup.md')
    }
    'claude:project' {
      Install-TemplateFile (Join-Path $TemplatesDir 'AGENTS.md') (Join-Path (Get-Location) 'CLAUDE.md')
    }
    'cursor:global' {
      Install-TemplateFile (Join-Path $TemplatesDir 'GEMINI.md') (Join-Path $env:USERPROFILE '.cursor\rules.md')
    }
    'cursor:project' {
      Install-TemplateFile (Join-Path $TemplatesDir 'AGENTS.md') (Join-Path (Get-Location) '.cursorrules')
    }
  }
}

$DestDir = Get-TargetDir -TargetAgent $Agent -TargetScope $Scope
Write-Output "Installing skills for [$Agent] (Scope: $Scope)..."
Write-Output "Target directory: $DestDir"

function Install-SingleSkill {
  param([string]$SkillName)
  $src = Join-Path $SkillsDir $SkillName
  $dest = Join-Path $DestDir $SkillName
  if (-not (Test-Path (Join-Path $src 'SKILL.md'))) {
    throw "Skill '$SkillName' not found in $SkillsDir"
  }
  if ($DryRun) {
    Write-Output "[DRY-RUN] Copy: $src -> $dest"
    return
  }
  New-Item -ItemType Directory -Force -Path $DestDir | Out-Null
  Copy-Item -Path $src -Destination $DestDir -Recurse -Force
  Write-Output "  [OK] Installed $SkillName -> $dest"
}

if (-not [string]::IsNullOrWhiteSpace($Skill) -and (-not $All)) {
  Install-SingleSkill $Skill
} else {
  Get-ChildItem -Path $SkillsDir -Directory | Sort-Object Name | ForEach-Object {
    if (Test-Path (Join-Path $_.FullName 'SKILL.md')) {
      Install-SingleSkill $_.Name
    }
  }
}

Write-Output 'Done!'
