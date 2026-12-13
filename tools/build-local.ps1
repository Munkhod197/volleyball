param(
    [ValidateSet('web', 'apk-debug', 'apk-release', 'appbundle')]
    [string]$Target = 'web',
    [string]$CacheRoot = 'D:\ubvc-build-cache',
    [string]$ApiUrl
)

$ErrorActionPreference = 'Stop'
$project = Split-Path -Parent $PSScriptRoot
$tempPath = Join-Path $CacheRoot 'temp'
$gradlePath = Join-Path $CacheRoot 'club-gradle-release'
foreach ($directory in @($tempPath, $gradlePath)) {
    New-Item -ItemType Directory -Path $directory -Force | Out-Null
}
$previous = @{}
$overrides = @{
    TEMP = $tempPath
    TMP = $tempPath
    GRADLE_USER_HOME = $gradlePath
}
foreach ($entry in $overrides.GetEnumerator()) {
    $previous[$entry.Key] = [Environment]::GetEnvironmentVariable($entry.Key, 'Process')
    [Environment]::SetEnvironmentVariable($entry.Key, $entry.Value, 'Process')
}

Push-Location -LiteralPath $project
try {
    $flutterArguments = switch ($Target) {
        'web' { @('build', 'web', '--no-web-resources-cdn', '--csp') }
        'apk-debug' { @('build', 'apk', '--debug') }
        'apk-release' { @('build', 'apk', '--release') }
        'appbundle' { @('build', 'appbundle', '--release') }
    }
    if (!$ApiUrl -and $Target -eq 'apk-debug') {
        $ApiUrl = 'http://10.0.2.2:8080/api/v1'
    }
    if (!$ApiUrl -and $Target -in @('apk-release', 'appbundle')) {
        throw 'Pass the API URL explicitly for a release build.'
    }
    if ($ApiUrl) {
        $flutterArguments += "--dart-define=CLUB_API_URL=$ApiUrl"
    }
    & flutter @flutterArguments
    if ($LASTEXITCODE -ne 0) {
        throw "Flutter build failed with exit code $LASTEXITCODE."
    }
}
finally {
    Pop-Location
    foreach ($entry in $previous.GetEnumerator()) {
        [Environment]::SetEnvironmentVariable($entry.Key, $entry.Value, 'Process')
    }
}