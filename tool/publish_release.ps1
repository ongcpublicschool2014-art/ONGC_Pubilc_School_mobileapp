<#
.SYNOPSIS
  Publishes a release APK to the phones (the in-app update, docs/DRIVER_APP_DESIGN.md
  decision 13): uploads it to the public bucket app-updates as
  fit-transport-crew-<version>.apk, then writes latest-crew-android.json pointing at it.
  Every phone offers it the next time the app starts (Settings -> Check for updates at once).

.DESCRIPTION
  Run it from the project folder after `flutter build apk --release --obfuscate
  --split-debug-info=build/symbols` (or with the APK from the GitHub release, -Apk).
  The version and build come from pubspec.yaml; raise them before each release, or the
  phones will not see a newer version.

  Needs the project's service-role key (Supabase -> Project Settings -> API keys), passed as
  -ServiceKey or in $env:SUPABASE_SERVICE_KEY. Never commit it or put it in a file of the repo.

.EXAMPLE
  .\tool\publish_release.ps1 -ProjectUrl https://esgguehqlymultdyccae.supabase.co -Notes "Tamil; the phone as the bus's GPS"
  .\tool\publish_release.ps1 -ProjectUrl https://esgguehqlymultdyccae.supabase.co -Mandatory -CreateBucket
#>
param(
  [Parameter(Mandatory = $true)] [string] $ProjectUrl,
  [string] $ServiceKey = $env:SUPABASE_SERVICE_KEY,
  [string] $Notes = '',
  [switch] $Mandatory,
  [switch] $CreateBucket,
  [string] $Apk = 'build\app\outputs\flutter-apk\app-release.apk'
)
$ErrorActionPreference = 'Stop'
if (-not $ServiceKey) { throw 'Give -ServiceKey, or set $env:SUPABASE_SERVICE_KEY.' }
if (-not (Test-Path $Apk)) { throw "No APK at $Apk. Build it first." }
$ProjectUrl = $ProjectUrl.TrimEnd('/')
$m = Select-String -Path pubspec.yaml -Pattern '^version:\s*([0-9.]+)\+([0-9]+)' | Select-Object -First 1
if (-not $m) { throw 'pubspec.yaml has no "version: x.y.z+build" line.' }
$version = $m.Matches[0].Groups[1].Value; $build = [int]$m.Matches[0].Groups[2].Value
$headers = @{ Authorization = "Bearer $ServiceKey"; apikey = $ServiceKey; 'x-upsert' = 'true' }

if ($CreateBucket) {
  try {
    Invoke-RestMethod -Method Post -Uri "$ProjectUrl/storage/v1/bucket" -Headers $headers -ContentType 'application/json' `
      -Body (@{ id = 'app-updates'; name = 'app-updates'; public = $true } | ConvertTo-Json) | Out-Null
    'Bucket app-updates made (public).'
  } catch { 'Bucket app-updates: ' + $_.ErrorDetails.Message }
}

$name = "fit-transport-crew-$version.apk"
"Uploading $name ({0:N1} MB)..." -f ((Get-Item $Apk).Length / 1MB)
Invoke-RestMethod -Method Post -Uri "$ProjectUrl/storage/v1/object/app-updates/$name" -Headers $headers `
  -ContentType 'application/vnd.android.package-archive' -InFile $Apk | Out-Null

$note = [ordered]@{
  version = $version; build = $build
  url = "$ProjectUrl/storage/v1/object/public/app-updates/$name"
  notes = $Notes; mandatory = [bool]$Mandatory
} | ConvertTo-Json
$tmp = New-TemporaryFile
[IO.File]::WriteAllText($tmp, $note)
Invoke-RestMethod -Method Post -Uri "$ProjectUrl/storage/v1/object/app-updates/latest-crew-android.json" `
  -Headers ($headers + @{ 'cache-control' = 'max-age=60' }) -ContentType 'application/json' -InFile $tmp | Out-Null
Remove-Item $tmp
"Published $version (build $build). The phones offer it when the app next starts."
$note
