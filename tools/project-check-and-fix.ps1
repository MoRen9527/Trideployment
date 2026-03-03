param(
  [Parameter(Mandatory = $true)]
  [string]$ProjectPath,
  [switch]$ApplyFixes,
  [string]$PlanOutputPath = ""
)

$scriptDir = Split-Path -Parent $MyInvocation.MyCommand.Path
$projectName = Split-Path $ProjectPath -Leaf
$reportsDir = Join-Path $scriptDir '../_reports'
New-Item -ItemType Directory -Path $reportsDir -Force | Out-Null

$reportPath = Join-Path $reportsDir ("{0}-audit.json" -f $projectName)
if ([string]::IsNullOrWhiteSpace($PlanOutputPath)) {
  $PlanOutputPath = Join-Path $reportsDir ("{0}-pr-plan.md" -f $projectName)
}

& (Join-Path $scriptDir 'audit-project.ps1') -ProjectPath $ProjectPath -OutputPath $reportPath

$report = Get-Content $reportPath -Raw | ConvertFrom-Json
$needCi = $report.missing -contains 'ciWorkflow'
$needDocker = $report.missing -contains 'dockerfile'
$needK8s = $report.missing -contains 'k8sManifest'

$lines = @(
  "# PR Remediation Plan: $projectName",
  "",
  "- Project: $($report.projectPath)",
  "- Score: $($report.score)",
  "- Missing: $([string]::Join(', ', @($report.missing)))",
  "",
  "## Proposed patches",
  ""
)

if (-not $needCi -and -not $needDocker -and -not $needK8s) {
  $lines += "- No patch required."
} else {
  if ($needCi) { $lines += "- Add CI workflow: .github/workflows/quality-gate.yml" }
  if ($needDocker) { $lines += "- Add Dockerfile from language template" }
  if ($needK8s) { $lines += "- Add K8s manifests under deploy/k8s/<app>" }
}

$previewCmd = ('pwsh ./tools/bootstrap-project.ps1 -ProjectPath "{0}" -WithCi:{1} -WithDocker:{2} -WithK8s:{3} -DryRun' -f $ProjectPath, $needCi, $needDocker, $needK8s)
$lines += ""
$lines += "## Preview command"
$lines += ""
$lines += '```powershell'
$lines += $previewCmd
$lines += '```'

Set-Content -Path $PlanOutputPath -Value ($lines -join [Environment]::NewLine) -Encoding UTF8
Write-Host ("PR plan generated: {0}" -f $PlanOutputPath)

if (-not $ApplyFixes) {
  & (Join-Path $scriptDir 'bootstrap-project.ps1') -ProjectPath $ProjectPath -WithCi:$needCi -WithDocker:$needDocker -WithK8s:$needK8s -DryRun
  Write-Host "Proposal mode completed. Use -ApplyFixes to apply scaffolding."
  exit 0
}

& (Join-Path $scriptDir 'bootstrap-project.ps1') -ProjectPath $ProjectPath -WithCi:$needCi -WithDocker:$needDocker -WithK8s:$needK8s
Write-Host "Fix scaffolding applied based on audit report."
