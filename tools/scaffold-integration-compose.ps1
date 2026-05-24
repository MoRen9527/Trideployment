param(
  [Parameter(Mandatory = $true)]
  [string]$ManifestPath,

  [string]$OutputPath = "",
  [string]$ProfilesRoot = "",
  [switch]$DryRun
)

$scriptDir = Split-Path -Parent $MyInvocation.MyCommand.Path
$repoRoot = Resolve-Path (Join-Path $scriptDir '..') -ErrorAction Stop

if ([string]::IsNullOrWhiteSpace($ProfilesRoot)) {
  $ProfilesRoot = Join-Path $repoRoot 'profiles'
}

if ([string]::IsNullOrWhiteSpace($OutputPath)) {
  $OutputPath = Join-Path (Split-Path -Parent $ManifestPath) 'docker-compose.integration.yml'
}

function Get-RelativePath {
  param(
    [Parameter(Mandatory = $true)]
    [string]$BasePath,

    [Parameter(Mandatory = $true)]
    [string]$TargetPath
  )

  $baseResolved = [System.IO.Path]::GetFullPath($BasePath)
  $targetResolved = [System.IO.Path]::GetFullPath($TargetPath)
  $baseUri = [System.Uri]($baseResolved.TrimEnd('\\') + '\\')
  $targetUri = [System.Uri]($targetResolved.TrimEnd('\\') + '\\')
  return [System.Uri]::UnescapeDataString($baseUri.MakeRelativeUri($targetUri).ToString()).TrimEnd('/').Replace('\\', '/')
}

function Add-Line {
  param(
    [System.Collections.Generic.List[string]]$Buffer,
    [int]$Indent,
    [string]$Text
  )

  $Buffer.Add((('  ' * $Indent) + $Text)) | Out-Null
}

function Add-ScalarMap {
  param(
    [System.Collections.Generic.List[string]]$Buffer,
    [int]$Indent,
    [string]$Key,
    $Map
  )

  if (-not $Map) {
    return
  }

  Add-Line -Buffer $Buffer -Indent $Indent -Text ($Key + ':')
  foreach ($property in $Map.PSObject.Properties) {
    Add-Line -Buffer $Buffer -Indent ($Indent + 1) -Text ($property.Name + ': ' + $property.Value)
  }
}

function Add-StringList {
  param(
    [System.Collections.Generic.List[string]]$Buffer,
    [int]$Indent,
    [string]$Key,
    [object[]]$Items
  )

  if (-not $Items -or $Items.Count -eq 0) {
    return
  }

  Add-Line -Buffer $Buffer -Indent $Indent -Text ($Key + ':')
  foreach ($item in $Items) {
    Add-Line -Buffer $Buffer -Indent ($Indent + 1) -Text ('- ' + $item)
  }
}

function Add-Ports {
  param(
    [System.Collections.Generic.List[string]]$Buffer,
    [int]$Indent,
    [object[]]$Ports
  )

  if (-not $Ports -or $Ports.Count -eq 0) {
    return
  }

  Add-Line -Buffer $Buffer -Indent $Indent -Text 'ports:'
  foreach ($port in $Ports) {
    Add-Line -Buffer $Buffer -Indent ($Indent + 1) -Text ('- "{0}:{1}"' -f $port.host, $port.container)
  }
}

function Add-Healthcheck {
  param(
    [System.Collections.Generic.List[string]]$Buffer,
    [int]$Indent,
    $Healthcheck
  )

  if (-not $Healthcheck) {
    return
  }

  Add-Line -Buffer $Buffer -Indent $Indent -Text 'healthcheck:'
  if ($Healthcheck.test) {
    Add-Line -Buffer $Buffer -Indent ($Indent + 1) -Text 'test:'
    foreach ($segment in $Healthcheck.test) {
      Add-Line -Buffer $Buffer -Indent ($Indent + 2) -Text ('- "{0}"' -f $segment)
    }
  }
  if ($Healthcheck.interval) {
    Add-Line -Buffer $Buffer -Indent ($Indent + 1) -Text ('interval: ' + $Healthcheck.interval)
  }
  if ($Healthcheck.timeout) {
    Add-Line -Buffer $Buffer -Indent ($Indent + 1) -Text ('timeout: ' + $Healthcheck.timeout)
  }
  if ($Healthcheck.retries) {
    Add-Line -Buffer $Buffer -Indent ($Indent + 1) -Text ('retries: ' + $Healthcheck.retries)
  }
}

$manifest = Get-Content $ManifestPath -Raw | ConvertFrom-Json
$outputDir = Split-Path -Parent $OutputPath
$lines = New-Object 'System.Collections.Generic.List[string]'
$skipped = New-Object 'System.Collections.Generic.List[string]'
$serviceCount = 0

Add-Line -Buffer $lines -Indent 0 -Text 'name: tri-integration'
Add-Line -Buffer $lines -Indent 0 -Text 'services:'

foreach ($repo in $manifest.repos) {
  $repoKey = $repo.name.ToLower()
  $profilePath = Join-Path $ProfilesRoot (Join-Path $repoKey 'profile.json')
  if (-not (Test-Path $profilePath)) {
    $skipped.Add(($repo.name + ': profile not found')) | Out-Null
    continue
  }

  $profile = Get-Content $profilePath -Raw | ConvertFrom-Json
  if (-not $profile.integration -or -not $profile.integration.composeEnabled) {
    $reason = if ($profile.integration.notes) { [string]$profile.integration.notes } else { 'compose disabled' }
    $skipped.Add(($repo.name + ': ' + $reason)) | Out-Null
    continue
  }

  $repoAbsolutePath = [string]$repo.absolutePath
  foreach ($service in $profile.integration.services) {
    $serviceCount += 1
    Add-Line -Buffer $lines -Indent 1 -Text ($service.name + ':')

    if ($service.build) {
      $buildContextAbsolute = Join-Path $repoAbsolutePath ([string]$service.build.context)
      $buildContextRelative = Get-RelativePath -BasePath $outputDir -TargetPath $buildContextAbsolute
      Add-Line -Buffer $lines -Indent 2 -Text 'build:'
      Add-Line -Buffer $lines -Indent 3 -Text ('context: ' + $buildContextRelative)
      if ($service.build.dockerfile) {
        Add-Line -Buffer $lines -Indent 3 -Text ('dockerfile: ' + $service.build.dockerfile)
      }
    }

    if ($service.image) {
      Add-Line -Buffer $lines -Indent 2 -Text ('image: ' + $service.image)
    }

    if ($service.workingDir) {
      Add-Line -Buffer $lines -Indent 2 -Text ('working_dir: ' + $service.workingDir)
    }

    Add-StringList -Buffer $lines -Indent 2 -Key 'command' -Items @($service.command)
    Add-Ports -Buffer $lines -Indent 2 -Ports @($service.ports)
    Add-ScalarMap -Buffer $lines -Indent 2 -Key 'environment' -Map $service.environment

    if ($service.dependsOn -and $service.dependsOn.Count -gt 0) {
      Add-Line -Buffer $lines -Indent 2 -Text 'depends_on:'
      foreach ($dependency in $service.dependsOn) {
        Add-Line -Buffer $lines -Indent 3 -Text ($dependency + ':')
        Add-Line -Buffer $lines -Indent 4 -Text 'condition: service_started'
      }
    }

    if ($service.volumes -and $service.volumes.Count -gt 0) {
      Add-Line -Buffer $lines -Indent 2 -Text 'volumes:'
      foreach ($volume in $service.volumes) {
        $parts = ([string]$volume) -split ':', 2
        if ($parts.Count -eq 2) {
          $hostPath = Get-RelativePath -BasePath $outputDir -TargetPath (Join-Path $repoAbsolutePath $parts[0])
          Add-Line -Buffer $lines -Indent 3 -Text ('- ' + $hostPath + ':' + $parts[1])
        } else {
          Add-Line -Buffer $lines -Indent 3 -Text ('- ' + $volume)
        }
      }
    }

    Add-Healthcheck -Buffer $lines -Indent 2 -Healthcheck $service.healthcheck
    Add-Line -Buffer $lines -Indent 2 -Text 'networks:'
    Add-Line -Buffer $lines -Indent 3 -Text '- tri-integration'
  }
}

Add-Line -Buffer $lines -Indent 0 -Text 'networks:'
Add-Line -Buffer $lines -Indent 1 -Text 'tri-integration:'
Add-Line -Buffer $lines -Indent 2 -Text 'driver: bridge'

$composeContent = ($lines -join [Environment]::NewLine)

if ($DryRun) {
  Write-Host ("[DryRun] Compose file: {0}" -f $OutputPath)
  Write-Host $composeContent
  Write-Host ("Included services: {0}" -f $serviceCount)
  if ($skipped.Count -gt 0) {
    Write-Host 'Skipped repos:'
    foreach ($item in $skipped) {
      Write-Host ('- ' + $item)
    }
  }
  exit 0
}

New-Item -ItemType Directory -Path $outputDir -Force | Out-Null
Set-Content -Path $OutputPath -Value $composeContent -Encoding UTF8
Write-Host ("Compose generated: {0}" -f $OutputPath)
Write-Host ("Included services: {0}" -f $serviceCount)
if ($skipped.Count -gt 0) {
  Write-Host 'Skipped repos:'
  foreach ($item in $skipped) {
    Write-Host ('- ' + $item)
  }
}