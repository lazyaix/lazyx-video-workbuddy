<#
.SYNOPSIS
  LazyX CodeReel companion binary (`lazyx-video.exe`) verified installer for Windows x64 (Public Beta).
  Built on a 100% pure-OSI (MIT / Apache-2.0) stack, zero Node.js dependency.
.EXAMPLE
  .\scripts\install.ps1 -Version 0.1.0 -PrintMcp -RegisterWorkBuddy
  .\scripts\install.ps1 -FromArchive .\dist\release\lazyx-video-v0.1.0-windows-x64.zip
#>
param(
  [string]$Version = "0.1.0",
  [string]$FromArchive = "",
  [string]$ExpectedSha256 = "",
  [string]$InstallDir = "$env:LOCALAPPDATA\lazyx-video\bin",
  [switch]$PrintMcp,
  [switch]$RegisterWorkBuddy
)

$ErrorActionPreference = "Stop"

$BaseUrl = if ($env:LAZYX_RELEASE_BASE_URL) {
  $env:LAZYX_RELEASE_BASE_URL
} else {
  "https://github.com/lazyaix/lazyx-video-workbuddy/releases/download"
}

$WbConfigDir = if ($env:WORKBUDDY_CONFIG_DIR) {
  $env:WORKBUDDY_CONFIG_DIR
} else {
  Join-Path $env:USERPROFILE ".workbuddy"
}

$Arch = if ([Environment]::Is64BitOperatingSystem) { "x64" } else { throw "64-bit Windows is required." }
$ArchiveName = "lazyx-video-v$Version-windows-$Arch.zip"
$TmpDir = Join-Path ([IO.Path]::GetTempPath()) ("lazyx-install-" + [Guid]::NewGuid().ToString("N"))
New-Item -ItemType Directory -Path $TmpDir -Force | Out-Null

try {
  if ($FromArchive -ne "") {
    if (-not (Test-Path -LiteralPath $FromArchive)) {
      throw "Archive not found: $FromArchive"
    }
    $ArchivePath = (Resolve-Path -LiteralPath $FromArchive).Path
    $ArchiveName = Split-Path -Leaf $ArchivePath
    $NearbySums = Join-Path (Split-Path -Parent $ArchivePath) "SHA256SUMS.txt"
    if ($ExpectedSha256 -eq "" -and (Test-Path -LiteralPath $NearbySums)) {
      foreach ($line in Get-Content -LiteralPath $NearbySums) {
        if ($line -match "^([0-9a-fA-F]{64})\s+$([Regex]::Escape($ArchiveName))$") {
          $ExpectedSha256 = $Matches[1].ToLowerInvariant()
          break
        }
      }
    }
  } else {
    $ArchivePath = Join-Path $TmpDir $ArchiveName
    $SumsPath = Join-Path $TmpDir "SHA256SUMS.txt"
    $DlPrefix = "$BaseUrl/v$Version"
    Write-Host "Downloading $ArchiveName from $DlPrefix..."
    Invoke-WebRequest -Uri "$DlPrefix/$ArchiveName" -OutFile $ArchivePath -UseBasicParsing
    if ($ExpectedSha256 -eq "") {
      Invoke-WebRequest -Uri "$DlPrefix/SHA256SUMS.txt" -OutFile $SumsPath -UseBasicParsing
      foreach ($line in Get-Content -LiteralPath $SumsPath) {
        if ($line -match "^([0-9a-fA-F]{64})\s+$([Regex]::Escape($ArchiveName))$") {
          $ExpectedSha256 = $Matches[1].ToLowerInvariant()
          break
        }
      }
    }
  }

  if ($ExpectedSha256 -ne "") {
    $Actual = (Get-FileHash -LiteralPath $ArchivePath -Algorithm SHA256).Hash.ToLowerInvariant()
    if ($Actual -ne $ExpectedSha256.ToLowerInvariant()) {
      throw "SHA-256 mismatch for $ArchiveName (expected $ExpectedSha256, got $Actual)"
    }
    Write-Host "OK: SHA-256 verified ($Actual)"
  } else {
    Write-Warning "No SHA256SUMS.txt or -ExpectedSha256 supplied; skipping checksum check."
  }

  $ExtractDir = Join-Path $TmpDir "extract"
  Expand-Archive -LiteralPath $ArchivePath -DestinationPath $ExtractDir -Force
  $BinFound = Get-ChildItem -Path $ExtractDir -Recurse -Filter "lazyx-video.exe" | Select-Object -First 1
  if (-not $BinFound) {
    throw "Archive did not contain lazyx-video.exe"
  }

  New-Item -ItemType Directory -Path $InstallDir -Force | Out-Null
  $TargetExe = Join-Path $InstallDir "lazyx-video.exe"
  $TmpExe = Join-Path $InstallDir (".lazyx-video.tmp." + $PID + ".exe")
  Copy-Item -LiteralPath $BinFound.FullName -Destination $TmpExe -Force
  Move-Item -LiteralPath $TmpExe -Destination $TargetExe -Force

  $UserPath = [Environment]::GetEnvironmentVariable("Path", "User")
  if ($UserPath -notlike "*$InstallDir*") {
    $NewPath = if ([string]::IsNullOrEmpty($UserPath)) { $InstallDir } else { "$UserPath;$InstallDir" }
    [Environment]::SetEnvironmentVariable("Path", $NewPath, "User")
    Write-Host "Added $InstallDir to User PATH (restart terminal / WorkBuddy to take effect)."
  }

  Write-Host "Installed (Windows Public Beta): $TargetExe"
  & $TargetExe --version

  if ($RegisterWorkBuddy) {
    New-Item -ItemType Directory -Path $WbConfigDir -Force | Out-Null
    $McpPath = Join-Path $WbConfigDir "mcp.json"
    $Obj = if (Test-Path -LiteralPath $McpPath) {
      Get-Content -LiteralPath $McpPath -Raw | ConvertFrom-Json
    } else {
      [PSCustomObject]@{}
    }
    if (-not ($Obj.PSObject.Properties.Name -contains "mcpServers")) {
      $Obj | Add-Member -NotePropertyName "mcpServers" -NotePropertyValue ([PSCustomObject]@{})
    }
    $Entry = [PSCustomObject]@{
      command = $TargetExe
      args = @("mcp")
    }
    if ($Obj.mcpServers.PSObject.Properties.Name -contains "lazyx-video") {
      $Obj.mcpServers."lazyx-video" = $Entry
    } else {
      $Obj.mcpServers | Add-Member -NotePropertyName "lazyx-video" -NotePropertyValue $Entry
    }
    $TmpMcp = "$McpPath.tmp"
    ($Obj | ConvertTo-Json -Depth 10) | Set-Content -LiteralPath $TmpMcp -Encoding UTF8
    Move-Item -LiteralPath $TmpMcp -Destination $McpPath -Force
    Write-Host "OK: registered lazyx-video MCP server in $McpPath (restart WorkBuddy to apply)"
  }

  if ($PrintMcp) {
    $Escaped = $TargetExe.Replace("\", "\\")
    Write-Host @"

WorkBuddy global MCP config ($WbConfigDir\mcp.json) or project .mcp.json:
{
  "mcpServers": {
    "lazyx-video": {
      "command": "$Escaped",
      "args": ["mcp"]
    }
  }
}
"@
  }
} finally {
  Remove-Item -LiteralPath $TmpDir -Recurse -Force -ErrorAction SilentlyContinue
}
