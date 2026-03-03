param(
  [Parameter(Mandatory = $true)]
  [string]$ProjectPath,
  [string]$Profile = "",
  [switch]$WithCi,
  [switch]$WithDocker,
  [switch]$WithK8s,
  [switch]$DryRun
)

$scriptDir = Split-Path -Parent $MyInvocation.MyCommand.Path
$root = (Resolve-Path $ProjectPath -ErrorAction Stop).Path
$repoName = Split-Path $root -Leaf
if ([string]::IsNullOrWhiteSpace($repoName)) {
  $repoName = (Get-Item $root).Name
}

function Detect-Language {
  if (Test-Path (Join-Path $root 'requirements.txt')) { return 'python' }
  if (Test-Path (Join-Path $root 'package.json')) { return 'node-ts' }
  if (Test-Path (Join-Path $root 'Cargo.toml')) { return 'rust' }
  if (Test-Path (Join-Path $root 'go.mod')) { return 'go' }
  return 'node-ts'
}

$lang = Detect-Language
if ($Profile -eq '') {
  $profileFile = Join-Path $scriptDir "../profiles/$repoName/profile.json"
  if (-not (Test-Path $profileFile)) {
    $profileFile = Join-Path $scriptDir "../profiles/$($repoName.ToLower())/profile.json"
  }
} else {
  $profileFile = Join-Path $scriptDir "../profiles/$Profile/profile.json"
}

$profile = $null
if (Test-Path $profileFile) {
  $profile = Get-Content $profileFile -Raw | ConvertFrom-Json
  $lang = $profile.language
}

$proposals = @()

if ($WithDocker) {
  $dockerTemplate = if ($profile) { [string]$profile.dockerTemplate } elseif ($lang -eq 'python') { 'Dockerfile.python' } else { 'Dockerfile.node' }
  $dockerSource = Join-Path $scriptDir "../templates/docker/$dockerTemplate"
  $dockerTarget = Join-Path $root 'Dockerfile'
  if (Test-Path $dockerSource) {
    $proposals += [ordered]@{ type = 'docker'; template = $dockerSource; target = $dockerTarget }
    if (-not $DryRun) {
      Copy-Item $dockerSource $dockerTarget -Force
      Write-Host "Dockerfile scaffolded: $dockerTemplate"
    }
  }
}

if ($WithCi) {
  $ciTemplate = if ($profile) { [string]$profile.ciTemplate } elseif ($lang -eq 'python') { 'github-actions-python.yml' } else { 'github-actions-node.yml' }
  $ciSource = Join-Path $scriptDir "../templates/ci/$ciTemplate"
  $ciDir = Join-Path $root '.github/workflows'
  $ciTarget = Join-Path $ciDir 'quality-gate.yml'
  if (Test-Path $ciSource) {
    $proposals += [ordered]@{ type = 'ci'; template = $ciSource; target = $ciTarget }
    if (-not $DryRun) {
      New-Item -ItemType Directory -Path $ciDir -Force | Out-Null
      Copy-Item $ciSource $ciTarget -Force
      Write-Host "CI scaffolded: $ciTemplate"
    }
  }
}

if ($WithK8s) {
  $appName = if ([string]::IsNullOrWhiteSpace($repoName)) { 'app' } else { $repoName.ToLower() }
  $ns = if ($profile) { [string]$profile.k8sDefaults.namespace } else { $appName }
  if ([string]::IsNullOrWhiteSpace($ns)) {
    $ns = $appName
  }
  $port = if ($profile) { [int]$profile.k8sDefaults.port } else { 8080 }
  $image = "ghcr.io/your-org/$appName:latest"

  $k8sOut = Join-Path $root 'deploy/k8s'
  $proposals += [ordered]@{ type = 'k8s'; template = '../templates/k8s/app/*'; target = (Join-Path $k8sOut $appName) }
  if (-not $DryRun) {
    & (Join-Path $scriptDir 'scaffold-k8s-app.ps1') -AppName $appName -Namespace $ns -Image $image -Port $port -OutputDir $k8sOut
  } else {
    & (Join-Path $scriptDir 'scaffold-k8s-app.ps1') -AppName $appName -Namespace $ns -Image $image -Port $port -OutputDir $k8sOut -DryRun
  }
}

if ($DryRun) {
  Write-Host "[DryRun] Proposed file changes for: $root"
  $proposals | ForEach-Object { Write-Host "- [$($_.type)] $($_.target) <= $($_.template)" }
} else {
  Write-Host "Bootstrap done for: $root"
}
