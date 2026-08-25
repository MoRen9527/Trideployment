param(
  [Parameter(Mandatory = $true)]
  [string]$AppName,
  [Parameter(Mandatory = $true)]
  [string]$Namespace,
  [Parameter(Mandatory = $true)]
  [string]$Image,
  [int]$Port = 8080,
  [string]$OutputDir = "./_generated",
  [switch]$DryRun
)

$scriptDir = Split-Path -Parent $MyInvocation.MyCommand.Path
$templateDir = Join-Path $scriptDir '../templates/k8s/app'
$out = Join-Path $OutputDir $AppName
$actions = @()

Get-ChildItem -Path $templateDir -File | ForEach-Object {
  $target = Join-Path $out $_.Name
  $actions += [ordered]@{
    type = 'k8s-manifest'
    template = $_.FullName
    target = $target
  }

  if (-not $DryRun) {
    New-Item -ItemType Directory -Force -Path $out | Out-Null
    $content = Get-Content $_.FullName -Raw
    # Must replace APP_NAMESPACE before APP_NAME to avoid APP_NAME corrupting APP_NAMESPACE
    $content = $content.Replace('APP_NAMESPACE', $Namespace)
    $content = $content.Replace('APP_NAME', $AppName)
    $content = $content.Replace('APP_IMAGE', $Image)
    $content = $content.Replace('APP_PORT', [string]$Port)
    Set-Content -Path $target -Value $content -Encoding UTF8
  }
}

if ($DryRun) {
  Write-Host "[DryRun] K8s manifests to be generated:"
  $actions | ForEach-Object { Write-Host "- $($_.target)" }
} else {
  Write-Host "K8s app manifests generated: $out"
}
