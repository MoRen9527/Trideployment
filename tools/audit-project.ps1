param(
  [Parameter(Mandatory = $true)]
  [string]$ProjectPath,
  [string]$OutputPath = "./tritest-report.json"
)

$resolved = Resolve-Path $ProjectPath -ErrorAction Stop
$root = $resolved.Path

function Test-AnyPath {
  param([string[]]$Patterns)
  $files = Get-ChildItem -Path $root -Recurse -File -ErrorAction SilentlyContinue |
    Where-Object { $_.FullName -notmatch '\\(node_modules|reference|\.git|out|build|dist|coverage|\.vscode-test)\\' }
  foreach ($p in $Patterns) {
    if ($files | Where-Object { $_.Name -like $p } | Select-Object -First 1) {
      return $true
    }
  }
  return $false
}

$hasPackageJson = Test-Path (Join-Path $root 'package.json')
$hasPyReq = Test-Path (Join-Path $root 'requirements.txt')
$hasCargo = Test-Path (Join-Path $root 'Cargo.toml')
$hasGo = Test-Path (Join-Path $root 'go.mod')
$hasCpp = Test-AnyPath @('CMakeLists.txt', '*.vcxproj')

$langs = @()
if ($hasPackageJson) { $langs += 'node-ts' }
if ($hasPyReq) { $langs += 'python' }
if ($hasCargo) { $langs += 'rust' }
if ($hasGo) { $langs += 'go' }
if ($hasCpp) { $langs += 'cpp' }

$checks = [ordered]@{}
$checks.testsDir = Test-Path (Join-Path $root 'tests')
$checks.e2eDir = (Test-Path (Join-Path $root 'e2e')) -or (Test-Path (Join-Path $root 'tests/e2e'))
$checks.ciWorkflow = Test-AnyPath @('*.yml', '*.yaml') -and (Test-Path (Join-Path $root '.github/workflows'))
$checks.dockerfile = Test-AnyPath @('Dockerfile', 'Dockerfile.*')
$checks.k8sManifest = (Test-AnyPath @('*.yaml', '*.yml')) -and ((Test-Path (Join-Path $root 'k8s')) -or (Test-Path (Join-Path $root 'deploy')))
$checks.coverageConfig = Test-AnyPath @('vitest.config.*', 'jest.config.*', 'pytest.ini', 'pyproject.toml')

$total = $checks.Keys.Count
$passed = ($checks.Values | Where-Object { $_ -eq $true }).Count
$score = [math]::Round(($passed * 100.0 / [math]::Max(1, $total)), 2)

$missing = @()
foreach ($k in $checks.Keys) {
  if (-not $checks[$k]) { $missing += $k }
}

$report = [ordered]@{
  projectPath = $root
  languages = $langs
  score = $score
  checks = $checks
  missing = $missing
  recommendation = @(
    'Add layered test directories: unit/integration/e2e',
    'Add CI workflow: compile + test + coverage',
    'Add Dockerfile and Kubernetes manifests',
    'Enable visual coverage artifacts: html/lcov'
  )
}

$report | ConvertTo-Json -Depth 6 | Set-Content -Path $OutputPath -Encoding UTF8
Write-Host "Audit report generated: $OutputPath"
Write-Host "Score: $score"
