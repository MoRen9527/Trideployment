param(
  [Parameter(Mandatory = $true)]
  [string]$ManifestPath,

  [string]$ProfilesRoot = "",
  [string]$OutputPath = "",
  [switch]$DryRun
)

$scriptDir = Split-Path -Parent $MyInvocation.MyCommand.Path
$repoRoot = Resolve-Path (Join-Path $scriptDir '..') -ErrorAction Stop

if ([string]::IsNullOrWhiteSpace($ProfilesRoot)) {
  $ProfilesRoot = Join-Path $repoRoot 'profiles'
}

if ([string]::IsNullOrWhiteSpace($OutputPath)) {
  $OutputPath = Join-Path (Split-Path -Parent $ManifestPath) 'compatibility-matrix.md'
}

function Resolve-ProfilePath {
  param(
    [Parameter(Mandatory = $true)]
    [string]$ProfilesDirectory,

    [Parameter(Mandatory = $true)]
    [string]$RepoName
  )

  $directPath = Join-Path $ProfilesDirectory (Join-Path $RepoName.ToLower() 'profile.json')
  if (Test-Path $directPath) {
    return $directPath
  }

  return $null
}

function Get-OptionalStringProperty {
  param(
    [Parameter(Mandatory = $true)]
    $Object,

    [Parameter(Mandatory = $true)]
    [string]$PropertyName,

    [string]$DefaultValue = ''
  )

  if ($null -eq $Object) {
    return $DefaultValue
  }

  $prop = $Object.PSObject.Properties[$PropertyName]
  if ($null -eq $prop -or $null -eq $prop.Value -or [string]::IsNullOrWhiteSpace([string]$prop.Value)) {
    return $DefaultValue
  }

  return [string]$prop.Value
}

function Get-ConsumerServiceName {
  param(
    [Parameter(Mandatory = $true)]
    $Profile
  )

  if ($null -eq $Profile) {
    return '-'
  }

  $integration = $Profile.PSObject.Properties['integration']
  if ($null -eq $integration -or $null -eq $integration.Value) {
    return '-'
  }

  $services = $integration.Value.PSObject.Properties['services']
  if ($null -eq $services -or $null -eq $services.Value) {
    return '-'
  }

  $serviceList = @($services.Value)
  if ($serviceList.Count -eq 0 -or $null -eq $serviceList[0]) {
    return '-'
  }

  return Get-OptionalStringProperty -Object $serviceList[0] -PropertyName 'name' -DefaultValue '-'
}

function Get-DependencyKey {
  param(
    [Parameter(Mandatory = $true)]
    [string]$ConsumerRepo,

    [Parameter(Mandatory = $true)]
    [string]$ConsumerService,

    [Parameter(Mandatory = $true)]
    [string]$ProviderRepo,

    [Parameter(Mandatory = $true)]
    [string]$ProviderService,

    [Parameter(Mandatory = $true)]
    [string]$Lane,

    [Parameter(Mandatory = $true)]
    [string]$Status
  )

  return ("{0}|{1}|{2}|{3}|{4}|{5}" -f $ConsumerRepo, $ConsumerService, $ProviderRepo, $ProviderService, $Lane, $Status).ToLowerInvariant()
}

function Add-DependencyRow {
  param(
    [AllowNull()]
    [AllowEmptyCollection()]
    $TargetList,

    [AllowNull()]
    $SeenKeys,

    [Parameter(Mandatory = $true)]
    [pscustomobject]$Row
  )

  if ($null -eq $TargetList -or $null -eq $SeenKeys) {
    return
  }

  $key = Get-DependencyKey -ConsumerRepo $Row.ConsumerRepo -ConsumerService $Row.ConsumerService -ProviderRepo $Row.ProviderRepo -ProviderService $Row.ProviderService -Lane $Row.Lane -Status $Row.Status
  if ($SeenKeys.Contains($key)) {
    return
  }

  $SeenKeys.Add($key) | Out-Null
  $TargetList.Add($Row) | Out-Null
}

$manifest = Get-Content $ManifestPath -Raw | ConvertFrom-Json
$lines = New-Object 'System.Collections.Generic.List[string]'
$rows = New-Object 'System.Collections.Generic.List[object]'
$plannedRows = New-Object 'System.Collections.Generic.List[object]'
$standalone = New-Object 'System.Collections.Generic.List[object]'
$activeKeys = New-Object 'System.Collections.Generic.HashSet[string]'
$plannedKeys = New-Object 'System.Collections.Generic.HashSet[string]'

foreach ($repo in $manifest.repos) {
  $profilePath = Resolve-ProfilePath -ProfilesDirectory $ProfilesRoot -RepoName ([string]$repo.name)
  if (-not $profilePath) {
    $standalone.Add([pscustomobject]@{
      Repo = [string]$repo.name
      VersionSource = 'unknown'
      Notes = 'Profile not found.'
    }) | Out-Null
    continue
  }

  $profile = Get-Content $profilePath -Raw | ConvertFrom-Json
  $versionSource = if ($profile.compatibility.versionSource) { [string]$profile.compatibility.versionSource } else { 'unspecified' }

  if ($profile.compatibility.consumes) {
    foreach ($dependency in $profile.compatibility.consumes) {
      $dependencyStatus = Get-OptionalStringProperty -Object $dependency -PropertyName 'status' -DefaultValue 'active'
      $dependencyLane = Get-OptionalStringProperty -Object $dependency -PropertyName 'lane' -DefaultValue 'unspecified'
      $consumerServiceName = Get-OptionalStringProperty -Object $dependency -PropertyName 'consumerService' -DefaultValue ''
      if ([string]::IsNullOrWhiteSpace($consumerServiceName)) {
        $consumerServiceName = Get-ConsumerServiceName -Profile $profile
      }
      if ($dependencyStatus -eq 'planned') {
        $targetList = $plannedRows
        $targetKeys = $plannedKeys
      } else {
        $targetList = $rows
        $targetKeys = $activeKeys
      }
      Add-DependencyRow -TargetList $targetList -SeenKeys $targetKeys -Row ([pscustomobject]@{
        ConsumerRepo = [string]$repo.name
        ConsumerService = $consumerServiceName
        ProviderRepo = [string]$dependency.providerRepo
        ProviderService = [string]$dependency.providerService
        Lane = $dependencyLane
        Status = $dependencyStatus
        Protocol = [string]$dependency.protocol
        Surface = [string]$dependency.surface
        VersionRule = [string]$dependency.versionRule
        Validation = [string]$dependency.validation
        VersionSource = $versionSource
        Notes = [string]$dependency.notes
      })
    }
  } elseif ($profile.compatibility.provides) {
    $firstProvide = $profile.compatibility.provides[0]
    $provideLane = Get-OptionalStringProperty -Object $firstProvide -PropertyName 'lane' -DefaultValue 'unspecified'
    $provideStatus = Get-OptionalStringProperty -Object $firstProvide -PropertyName 'status' -DefaultValue 'active'
    $standalone.Add([pscustomobject]@{
      Repo = [string]$repo.name
      VersionSource = $versionSource
      Notes = ("Provider-side contract for {0}/{1} [{2}, {3}]. Compatibility is enforced via consumer rows and coordinated release checks." -f $firstProvide.consumerRepo, $firstProvide.consumerService, $provideLane, $provideStatus)
    }) | Out-Null
  } elseif ($profile.compatibility.notes) {
    $standalone.Add([pscustomobject]@{
      Repo = [string]$repo.name
      VersionSource = $versionSource
      Notes = [string]$profile.compatibility.notes
    }) | Out-Null
  } else {
    $standalone.Add([pscustomobject]@{
      Repo = [string]$repo.name
      VersionSource = $versionSource
      Notes = 'No explicit compatibility dependency recorded.'
    }) | Out-Null
  }
}

foreach ($repo in $manifest.repos) {
  $profilePath = Resolve-ProfilePath -ProfilesDirectory $ProfilesRoot -RepoName ([string]$repo.name)
  if (-not $profilePath) {
    continue
  }

  $profile = Get-Content $profilePath -Raw | ConvertFrom-Json
  $versionSource = if ($profile.compatibility.versionSource) { [string]$profile.compatibility.versionSource } else { 'unspecified' }
  if (-not $profile.compatibility.provides) {
    continue
  }

  foreach ($provide in $profile.compatibility.provides) {
    $provideStatus = Get-OptionalStringProperty -Object $provide -PropertyName 'status' -DefaultValue 'active'
    $provideLane = Get-OptionalStringProperty -Object $provide -PropertyName 'lane' -DefaultValue 'unspecified'
    if ($provideStatus -ne 'planned') {
      continue
    }
    if ($provideStatus -eq 'planned') {
      $targetList = $plannedRows
      $targetKeys = $plannedKeys
    } else {
      $targetList = $rows
      $targetKeys = $activeKeys
    }
    Add-DependencyRow -TargetList $targetList -SeenKeys $targetKeys -Row ([pscustomobject]@{
      ConsumerRepo = [string]$provide.consumerRepo
      ConsumerService = [string]$provide.consumerService
      ProviderRepo = [string]$repo.name
      ProviderService = Get-OptionalStringProperty -Object $provide -PropertyName 'providerService' -DefaultValue '-'
      Lane = $provideLane
      Status = $provideStatus
      Protocol = [string]$provide.protocol
      Surface = [string]$provide.surface
      VersionRule = [string]$provide.versionRule
      Validation = [string]$provide.validation
      VersionSource = $versionSource
      Notes = ((Get-OptionalStringProperty -Object $provide -PropertyName 'notes' -DefaultValue '') + ' [provider-declared]')
    })
  }
}

$generatedAt = Get-Date -Format 'yyyy-MM-dd HH:mm:ss'
$lines.Add('# Compatibility Matrix') | Out-Null
$lines.Add('') | Out-Null
$lines.Add(("- Workspace: {0}" -f $manifest.workspaceName)) | Out-Null
$lines.Add(("- Generated At: {0}" -f $generatedAt)) | Out-Null
$lines.Add(("- Source Manifest: {0}" -f $ManifestPath.Replace('\\', '/'))) | Out-Null
$lines.Add('') | Out-Null
$lines.Add('## Active Runtime Dependencies') | Out-Null
$lines.Add('') | Out-Null

if ($rows.Count -eq 0) {
  $lines.Add('No active runtime dependencies recorded.') | Out-Null
} else {
  $lines.Add('| Consumer Repo | Consumer Service | Provider Repo | Provider Service | Lane | Status | Protocol | Surface | Version Rule | Validation | Version Source | Notes |') | Out-Null
  $lines.Add('| --- | --- | --- | --- | --- | --- | --- | --- | --- | --- | --- | --- |') | Out-Null
  foreach ($row in $rows) {
    $line = "| {0} | {1} | {2} | {3} | {4} | {5} | {6} | {7} | {8} | {9} | {10} | {11} |" -f $row.ConsumerRepo, $row.ConsumerService, $row.ProviderRepo, $row.ProviderService, $row.Lane, $row.Status, $row.Protocol, $row.Surface, $row.VersionRule, $row.Validation, $row.VersionSource, $row.Notes
    $lines.Add($line) | Out-Null
  }
}

$lines.Add('') | Out-Null
$lines.Add('## Planned Or Optional Dependencies') | Out-Null
$lines.Add('') | Out-Null
if ($plannedRows.Count -eq 0) {
  $lines.Add('No planned or optional dependencies recorded.') | Out-Null
} else {
  $lines.Add('| Consumer Repo | Consumer Service | Provider Repo | Provider Service | Lane | Status | Protocol | Surface | Version Rule | Validation | Version Source | Notes |') | Out-Null
  $lines.Add('| --- | --- | --- | --- | --- | --- | --- | --- | --- | --- | --- | --- |') | Out-Null
  foreach ($row in $plannedRows) {
    $line = "| {0} | {1} | {2} | {3} | {4} | {5} | {6} | {7} | {8} | {9} | {10} | {11} |" -f $row.ConsumerRepo, $row.ConsumerService, $row.ProviderRepo, $row.ProviderService, $row.Lane, $row.Status, $row.Protocol, $row.Surface, $row.VersionRule, $row.Validation, $row.VersionSource, $row.Notes
    $lines.Add($line) | Out-Null
  }
}

$lines.Add('') | Out-Null
$lines.Add('## Standalone Or Separately Governed Repos') | Out-Null
$lines.Add('') | Out-Null
$lines.Add('| Repo | Version Source | Notes |') | Out-Null
$lines.Add('| --- | --- | --- |') | Out-Null
foreach ($item in $standalone) {
  $lines.Add(("| {0} | {1} | {2} |" -f $item.Repo, $item.VersionSource, $item.Notes)) | Out-Null
}

$lines.Add('') | Out-Null
$lines.Add('## Release Rule') | Out-Null
$lines.Add('') | Out-Null
$lines.Add('1. Any runtime-facing API change must update the relevant profile compatibility metadata.') | Out-Null
$lines.Add('2. Any frontend release that depends on backend behavior must be validated against the target backend build before promotion.') | Out-Null
$lines.Add('3. Breaking contract changes are not considered releasable until this matrix and the corresponding smoke tests are updated together.') | Out-Null

$content = $lines -join [Environment]::NewLine

if ($DryRun) {
  Write-Host ("[DryRun] Compatibility matrix: {0}" -f $OutputPath)
  Write-Host $content
  exit 0
}

New-Item -ItemType Directory -Path (Split-Path -Parent $OutputPath) -Force | Out-Null
Set-Content -Path $OutputPath -Value $content -Encoding UTF8
Write-Host ("Compatibility matrix generated: {0}" -f $OutputPath)