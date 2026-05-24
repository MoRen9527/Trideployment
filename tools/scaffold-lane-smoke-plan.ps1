param(
  [Parameter(Mandatory = $true)]
  [string]$ManifestPath,

  [string]$ProfilesRoot = "",
  [string]$Lane = "desktop-product",
  [string]$OutputPath = "",
  [switch]$DryRun
)

$scriptDir = Split-Path -Parent $MyInvocation.MyCommand.Path
$repoRoot = Resolve-Path (Join-Path $scriptDir '..') -ErrorAction Stop

if ([string]::IsNullOrWhiteSpace($ProfilesRoot)) {
  $ProfilesRoot = Join-Path $repoRoot 'profiles'
}

if ([string]::IsNullOrWhiteSpace($OutputPath)) {
  $OutputPath = Join-Path (Split-Path -Parent $ManifestPath) ("{0}-smoke-plan.md" -f $Lane)
}

function Resolve-ProfilePath {
  param(
    [string]$ProfilesDirectory,
    [string]$RepoName
  )

  $path = Join-Path $ProfilesDirectory (Join-Path $RepoName.ToLower() 'profile.json')
  if (Test-Path $path) { return $path }
  return $null
}

function Get-OptionalStringProperty {
  param(
    $Object,
    [string]$PropertyName,
    [string]$DefaultValue = ''
  )

  if ($null -eq $Object) { return $DefaultValue }
  $prop = $Object.PSObject.Properties[$PropertyName]
  if ($null -eq $prop -or $null -eq $prop.Value -or [string]::IsNullOrWhiteSpace([string]$prop.Value)) { return $DefaultValue }
  return [string]$prop.Value
}

function Get-ConsumerServiceName {
  param(
    $Profile,
    $Dependency
  )

  $declaredConsumerService = Get-OptionalStringProperty -Object $Dependency -PropertyName 'consumerService' -DefaultValue ''
  if (-not [string]::IsNullOrWhiteSpace($declaredConsumerService)) {
    return $declaredConsumerService
  }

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

function Add-Dependency {
  param(
    $TargetList,
    $SeenKeys,
    [pscustomobject]$Dependency
  )

  $key = ('{0}|{1}|{2}|{3}|{4}' -f $Dependency.ConsumerRepo, $Dependency.ConsumerService, $Dependency.ProviderRepo, $Dependency.ProviderService, $Dependency.Status).ToLowerInvariant()
  if ($SeenKeys.Contains($key)) {
    return
  }

  $SeenKeys.Add($key) | Out-Null
  $TargetList.Add($Dependency) | Out-Null
}

function Add-RemoteModelApiChecklist {
  param(
    $Lines,
    $Dependency
  )

  if ($Dependency.ConsumerRepo -eq 'Opentride' -and $Dependency.ProviderRepo -eq 'Tristaciss') {
    $Lines.Add('#### Tool Profile: opencode') | Out-Null
    $Lines.Add('') | Out-Null
    $Lines.Add('- [ ] Launch the target Opentride environment with the intended opencode build under test.') | Out-Null
    $Lines.Add('- [ ] Configure opencode to use the intended Tristaciss OpenAI-compatible endpoint and credentials.') | Out-Null
    $Lines.Add('- [ ] Verify opencode can discover models through `/v1/models` before any chat request is sent.') | Out-Null
    $Lines.Add('- [ ] Execute at least one `/v1/chat/completions` flow through opencode and confirm the response shape remains compatible with the tool expectations.') | Out-Null
    $Lines.Add('- [ ] Confirm any model selection, provider metadata, and chat state exposed by opencode remain resumable after tool or IDE host restart.') | Out-Null
    $Lines.Add('') | Out-Null
    $Lines.Add('#### Future Vibing-Code Tool Variant') | Out-Null
    $Lines.Add('') | Out-Null
    $Lines.Add('- [ ] When a new Opentride tool is added, clone this section and replace `opencode` with the concrete tool identifier.') | Out-Null
    $Lines.Add('- [ ] Record any tool-specific auth, transport, or response-shape assumptions that differ from the opencode baseline.') | Out-Null
    return
  }

  if ($Dependency.ConsumerRepo -eq 'Tripilot' -and $Dependency.ProviderRepo -eq 'Opentride') {
    $Lines.Add('#### UI Shell Validation') | Out-Null
    $Lines.Add('') | Out-Null
    $Lines.Add('- [ ] Configure the target Opentride tool to use the intended Tristaciss model API endpoint and credentials.') | Out-Null
    $Lines.Add('- [ ] Verify the tool can discover models through the declared provider surface before sending a chat request.') | Out-Null
    $Lines.Add('- [ ] Confirm Tripilot reflects remote model configuration, session state, and approval flow without directly coupling to Tristaciss.') | Out-Null
    $Lines.Add('- [ ] Restart the tool session or IDE host and confirm Tripilot can still recover the displayed remote-model state from Opentride cleanly.') | Out-Null
    return
  }

  $Lines.Add('- [ ] Configure the consumer to point at the target provider.') | Out-Null
  $Lines.Add('- [ ] Verify authentication/configuration is accepted by the provider.') | Out-Null
  $Lines.Add('- [ ] Execute one end-to-end request across the declared surface.') | Out-Null
}

$manifest = Get-Content $ManifestPath -Raw | ConvertFrom-Json
$dependencies = New-Object 'System.Collections.Generic.List[object]'
$dependencyKeys = New-Object 'System.Collections.Generic.HashSet[string]'

foreach ($repo in $manifest.repos) {
  $profilePath = Resolve-ProfilePath -ProfilesDirectory $ProfilesRoot -RepoName ([string]$repo.name)
  if (-not $profilePath) { continue }
  $profile = Get-Content $profilePath -Raw | ConvertFrom-Json
  if (-not $profile.compatibility -or -not $profile.compatibility.consumes) { continue }
  foreach ($dependency in $profile.compatibility.consumes) {
    $dependencyLane = Get-OptionalStringProperty -Object $dependency -PropertyName 'lane' -DefaultValue 'unspecified'
    $dependencyStatus = Get-OptionalStringProperty -Object $dependency -PropertyName 'status' -DefaultValue 'active'
    if ($dependencyLane -ne $Lane -or $dependencyStatus -ne 'active') { continue }
    Add-Dependency -TargetList $dependencies -SeenKeys $dependencyKeys -Dependency ([pscustomobject]@{
      ConsumerRepo = [string]$repo.name
      ConsumerService = Get-ConsumerServiceName -Profile $profile -Dependency $dependency
      ProviderRepo = [string]$dependency.providerRepo
      ProviderService = [string]$dependency.providerService
      Status = $dependencyStatus
      Surface = [string]$dependency.surface
      Validation = [string]$dependency.validation
      Notes = [string]$dependency.notes
      Source = 'consumer-declared'
    })
  }
}

foreach ($repo in $manifest.repos) {
  $profilePath = Resolve-ProfilePath -ProfilesDirectory $ProfilesRoot -RepoName ([string]$repo.name)
  if (-not $profilePath) { continue }

  $profile = Get-Content $profilePath -Raw | ConvertFrom-Json
  if (-not $profile.compatibility -or -not $profile.compatibility.provides) { continue }
  foreach ($provide in $profile.compatibility.provides) {
    $provideLane = Get-OptionalStringProperty -Object $provide -PropertyName 'lane' -DefaultValue 'unspecified'
    $provideStatus = Get-OptionalStringProperty -Object $provide -PropertyName 'status' -DefaultValue 'active'
    if ($provideLane -ne $Lane -or $provideStatus -ne 'planned') { continue }
    Add-Dependency -TargetList $dependencies -SeenKeys $dependencyKeys -Dependency ([pscustomobject]@{
      ConsumerRepo = [string]$provide.consumerRepo
      ConsumerService = Get-OptionalStringProperty -Object $provide -PropertyName 'consumerService' -DefaultValue '-'
      ProviderRepo = [string]$repo.name
      ProviderService = Get-OptionalStringProperty -Object $provide -PropertyName 'providerService' -DefaultValue '-'
      Status = $provideStatus
      Surface = [string]$provide.surface
      Validation = [string]$provide.validation
      Notes = ((Get-OptionalStringProperty -Object $provide -PropertyName 'notes' -DefaultValue '') + ' [provider-declared]').Trim()
      Source = 'provider-declared'
    })
  }
}

$lines = New-Object 'System.Collections.Generic.List[string]'
$lines.Add(("# {0} Smoke Plan" -f $Lane)) | Out-Null
$lines.Add('') | Out-Null
$lines.Add(("- Workspace: {0}" -f $manifest.workspaceName)) | Out-Null
$lines.Add(("- Lane: {0}" -f $Lane)) | Out-Null
$lines.Add(("- Generated At: {0}" -f (Get-Date -Format 'yyyy-MM-dd HH:mm:ss'))) | Out-Null
$lines.Add('') | Out-Null

if ($dependencies.Count -eq 0) {
  $lines.Add('No dependencies found for this lane.') | Out-Null
} else {
  foreach ($dependency in $dependencies) {
    $lines.Add(("## {0} -> {1}" -f $dependency.ConsumerRepo, $dependency.ProviderRepo)) | Out-Null
    $lines.Add('') | Out-Null
    $lines.Add(("- Consumer: {0} / {1}" -f $dependency.ConsumerRepo, $dependency.ConsumerService)) | Out-Null
    $lines.Add(("- Provider: {0} / {1}" -f $dependency.ProviderRepo, $dependency.ProviderService)) | Out-Null
    $lines.Add(("- Status: {0}" -f $dependency.Status)) | Out-Null
    $lines.Add(("- Source: {0}" -f $dependency.Source)) | Out-Null
    $lines.Add(("- Surface: {0}" -f $dependency.Surface)) | Out-Null
    $lines.Add(("- Validation Focus: {0}" -f $dependency.Validation)) | Out-Null
    $lines.Add(("- Notes: {0}" -f $dependency.Notes)) | Out-Null
    $lines.Add('') | Out-Null
    $lines.Add('### Checklist') | Out-Null
    $lines.Add('') | Out-Null
    if ($Lane -eq 'desktop-product') {
      $lines.Add('- [ ] Launch VSCodium/VS Code extension host with the target Opentride integration build.') | Out-Null
      $lines.Add('- [ ] Open the Tripilot WebView and confirm the information panel loads without errors.') | Out-Null
      $lines.Add('- [ ] Trigger at least one approval-required action from an Opentride tool and verify Tripilot renders the approval UI.') | Out-Null
      $lines.Add('- [ ] Simulate IDE/session interruption and confirm Tripilot restores tool state and message history from Opentride on reopen.') | Out-Null
      $lines.Add('- [ ] Verify approval action results are reflected back into Opentride tool state after reconnect.') | Out-Null
    } elseif ($Lane -eq 'runtime-compose') {
      $lines.Add('- [ ] Start the compose stack and verify both consumer and provider services become healthy.') | Out-Null
      $lines.Add('- [ ] Confirm the consumer can load provider-backed configuration before the main UI flow begins.') | Out-Null
      $lines.Add('- [ ] Execute the primary end-to-end happy path from the consumer UI through the provider API.') | Out-Null
      $lines.Add('- [ ] Verify at least one regression-sensitive API surface used by the consumer, such as chat, config, or provider selection.') | Out-Null
      $lines.Add('- [ ] Restart one side of the compose stack and confirm the consumer can recover without manual environment reconfiguration.') | Out-Null
    } elseif ($Lane -eq 'remote-model-api') {
      Add-RemoteModelApiChecklist -Lines $lines -Dependency $dependency
    } else {
      $lines.Add('- [ ] Configure the consumer to point at the target provider.') | Out-Null
      $lines.Add('- [ ] Verify authentication/configuration is accepted by the provider.') | Out-Null
      $lines.Add('- [ ] Execute one end-to-end request across the declared surface.') | Out-Null
    }
    $lines.Add('- [ ] Record target build/version identifiers for both sides before sign-off.') | Out-Null
    $lines.Add('') | Out-Null
    $lines.Add('### Evidence') | Out-Null
    $lines.Add('') | Out-Null
    $lines.Add('- Build under test:') | Out-Null
    $lines.Add('- Test operator:') | Out-Null
    $lines.Add('- Result summary:') | Out-Null
    $lines.Add('- Follow-up issues:') | Out-Null
    $lines.Add('') | Out-Null
  }
}

$content = ($lines -join [Environment]::NewLine).TrimEnd()
if ($DryRun) {
  Write-Host ("[DryRun] Smoke plan: {0}" -f $OutputPath)
  Write-Host $content
  exit 0
}

New-Item -ItemType Directory -Path (Split-Path -Parent $OutputPath) -Force | Out-Null
Set-Content -Path $OutputPath -Value $content -Encoding UTF8
Write-Host ("Smoke plan generated: {0}" -f $OutputPath)