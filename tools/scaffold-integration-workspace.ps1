param(
  [Parameter(Mandatory = $true)]
  [string]$WorkspaceName,

  [Parameter(Mandatory = $true)]
  [string[]]$RepoPaths,

  [string]$OutputPath = "",
  [switch]$EmitManifest,
  [string]$ManifestPath = "",
  [switch]$DryRun
)

$scriptDir = Split-Path -Parent $MyInvocation.MyCommand.Path
$repoRoot = Resolve-Path (Join-Path $scriptDir '..') -ErrorAction Stop

if ([string]::IsNullOrWhiteSpace($OutputPath)) {
  $OutputPath = Join-Path $repoRoot ("_generated/{0}/{0}.code-workspace" -f $WorkspaceName)
}

$outputDir = Split-Path -Parent $OutputPath
if ([string]::IsNullOrWhiteSpace($ManifestPath)) {
  $ManifestPath = Join-Path $outputDir ("{0}.repos.json" -f $WorkspaceName)
}

function Get-RelativePath {
  param(
    [Parameter(Mandatory = $true)]
    [string]$BasePath,

    [Parameter(Mandatory = $true)]
    [string]$TargetPath
  )

  try {
    $baseResolved = [System.IO.Path]::GetFullPath($BasePath)
    $targetResolved = [System.IO.Path]::GetFullPath((Resolve-Path $TargetPath -ErrorAction Stop).Path)
    $baseUri = [System.Uri]($baseResolved.TrimEnd('\\') + '\\')
    $targetUri = [System.Uri]($targetResolved.TrimEnd('\\') + '\\')
    return [System.Uri]::UnescapeDataString($baseUri.MakeRelativeUri($targetUri).ToString()).TrimEnd('/').Replace('\\', '/')
  } catch {
    return (Resolve-Path $TargetPath -ErrorAction Stop).Path.Replace('\\', '/')
  }
}

function Test-TopLevelPattern {
  param(
    [Parameter(Mandatory = $true)]
    [string]$Root,

    [Parameter(Mandatory = $true)]
    [string[]]$Patterns
  )

  foreach ($pattern in $Patterns) {
    if (@(Get-ChildItem -Path $Root -Filter $pattern -File -ErrorAction SilentlyContinue).Count -gt 0) {
      return $true
    }
  }

  return $false
}

function Detect-Stack {
  param(
    [Parameter(Mandatory = $true)]
    [string]$Root
  )

  if (Test-Path (Join-Path $Root 'package.json')) { return 'node-ts' }
  if (Test-Path (Join-Path $Root 'requirements.txt')) { return 'python' }
  if (Test-Path (Join-Path $Root 'pyproject.toml')) { return 'python' }
  if (Test-Path (Join-Path $Root 'Cargo.toml')) { return 'rust' }
  if (Test-Path (Join-Path $Root 'go.mod')) { return 'go' }
  if (Test-Path (Join-Path $Root 'pom.xml')) { return 'java' }
  if (Test-TopLevelPattern -Root $Root -Patterns @('*.sln', '*.csproj')) { return 'dotnet' }
  if (Test-Path (Join-Path $Root 'CMakeLists.txt')) { return 'cpp' }
  return 'unknown'
}

$repoEntries = @()
foreach ($repoPath in $RepoPaths) {
  $resolvedRepo = Resolve-Path $repoPath -ErrorAction Stop
  $absolutePath = $resolvedRepo.Path
  $repoName = Split-Path $absolutePath -Leaf

  $repoEntries += [ordered]@{
    name = $repoName
    path = Get-RelativePath -BasePath $outputDir -TargetPath $absolutePath
    metadata = [ordered]@{
      absolutePath = $absolutePath
      stack = Detect-Stack -Root $absolutePath
      hasPackageJson = Test-Path (Join-Path $absolutePath 'package.json')
      hasTests = (Test-Path (Join-Path $absolutePath 'tests')) -or (Test-Path (Join-Path $absolutePath 'e2e'))
      hasDockerfile = Test-TopLevelPattern -Root $absolutePath -Patterns @('Dockerfile', 'Dockerfile.*')
      hasCompose = Test-TopLevelPattern -Root $absolutePath -Patterns @('docker-compose.yml', 'docker-compose.yaml', 'docker-compose.*.yml', 'docker-compose.*.yaml')
      hasK8s = (Test-Path (Join-Path $absolutePath 'deploy')) -or (Test-Path (Join-Path $absolutePath 'k8s')) -or (Test-Path (Join-Path $absolutePath 'charts'))
    }
  }
}

$workspace = [ordered]@{
  folders = @($repoEntries | ForEach-Object { [ordered]@{ name = $_.name; path = $_.path } })
  settings = [ordered]@{
    'files.watcherExclude' = [ordered]@{
      '**/node_modules/**' = $true
      '**/.git/**' = $true
      '**/dist/**' = $true
      '**/build/**' = $true
      '**/coverage/**' = $true
      '**/.turbo/**' = $true
      '**/.venv/**' = $true
      '**/__pycache__/**' = $true
      '**/.pytest_cache/**' = $true
      '**/.vscode-test/**' = $true
    }
    'search.exclude' = [ordered]@{
      '**/node_modules' = $true
      '**/dist' = $true
      '**/build' = $true
      '**/coverage' = $true
      '**/.turbo' = $true
      '**/.venv' = $true
      '**/__pycache__' = $true
      '**/.pytest_cache' = $true
      '**/.vscode-test' = $true
    }
  }
}

$resolvedOutputDir = $outputDir
if (Test-Path $outputDir) {
  $resolvedOutputDir = (Resolve-Path $outputDir -ErrorAction Stop).Path
}

$manifest = [ordered]@{
  workspaceName = $WorkspaceName
  generatedAt = (Get-Date).ToString('s')
  outputPath = $resolvedOutputDir
  repos = @($repoEntries | ForEach-Object {
    [ordered]@{
      name = $_.name
      relativePath = $_.path
      absolutePath = $_.metadata.absolutePath
      stack = $_.metadata.stack
      hasPackageJson = $_.metadata.hasPackageJson
      hasTests = $_.metadata.hasTests
      hasDockerfile = $_.metadata.hasDockerfile
      hasCompose = $_.metadata.hasCompose
      hasK8s = $_.metadata.hasK8s
    }
  })
}

$workspaceJson = $workspace | ConvertTo-Json -Depth 8
$manifestJson = $manifest | ConvertTo-Json -Depth 8

if ($DryRun) {
  Write-Host ("[DryRun] Workspace file: {0}" -f $OutputPath)
  Write-Host $workspaceJson
  if ($EmitManifest) {
    Write-Host ("[DryRun] Repo manifest: {0}" -f $ManifestPath)
    Write-Host $manifestJson
  }
  exit 0
}

New-Item -ItemType Directory -Path $outputDir -Force | Out-Null
Set-Content -Path $OutputPath -Value $workspaceJson -Encoding UTF8
Write-Host ("Workspace generated: {0}" -f $OutputPath)

if ($EmitManifest) {
  Set-Content -Path $ManifestPath -Value $manifestJson -Encoding UTF8
  Write-Host ("Repo manifest generated: {0}" -f $ManifestPath)
}