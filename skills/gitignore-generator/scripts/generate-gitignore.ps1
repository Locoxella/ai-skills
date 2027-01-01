<#
.SYNOPSIS
  Generate or update a two-section .gitignore file via gitignore.io API on Windows.
.EXAMPLE
  .\generate-gitignore.ps1 python node -Output .gitignore
#>
param(
  [Parameter(Mandatory = $true, Position = 0, ValueFromRemainingArguments = $true)]
  [string[]]$Targets,

  [string]$Output = ".gitignore"
)

$ErrorActionPreference = "Stop"

$baseTargets = @("linux", "macos", "windows", "visualstudiocode")
$allTargets = ($baseTargets + ($Targets | ForEach-Object { $_.ToLower().Trim() })) | Select-Object -Unique
$uri = "https://www.toptal.com/developers/gitignore/api/" + ($allTargets -join ",")

$section1 = (Invoke-RestMethod -Uri $uri -Method Get).TrimEnd()

$marker = "# Custom Project Rules"
$customSection = @"
$marker
.env*
*.local
secrets.*
*.db*
*.sqlite*
*.code-workspace
scratch/
tmp/
"@

if (Test-Path $Output) {
  $existing = Get-Content -Path $Output -Raw
  $idx = $existing.IndexOf($marker)
  if ($idx -ge 0) {
    $customSection = $existing.Substring($idx).TrimEnd()
  }
}

$content = "$section1`n`n$customSection`n"
Set-Content -Path $Output -Value $content -Encoding UTF8 -NoNewline
Write-Output "Updated $Output with targets: $($allTargets -join ', ')"
