$ErrorActionPreference = 'Stop'

Write-Host 'HY Academy - Flutter cache recovery' -ForegroundColor Cyan
Write-Host 'This script removes generated Flutter/Dart caches only; it does not delete source files.'

$projectPath = (Get-Location).Path
if ($projectPath -match '[^\x00-\x7F]' -or $projectPath -match '\s') {
    Write-Warning "The project path contains spaces or non-ASCII characters: $projectPath"
    Write-Warning 'For the analyzer LSP JSON truncation shown in your log, close VS Code/Android Studio and move the project to a simple path such as C:\HY_Academy, then run this script again.'
    $answer = Read-Host 'Continue cleaning in this path anyway? (y/N)'
    if ($answer -ne 'y' -and $answer -ne 'Y') { exit 1 }
}

if (-not (Test-Path '.\pubspec.yaml')) {
    throw 'pubspec.yaml was not found. Run this script from the HY_Academy project root.'
}

Write-Host '[1/4] flutter clean' -ForegroundColor Yellow
flutter clean
if ($LASTEXITCODE -ne 0) { throw "flutter clean failed with exit code $LASTEXITCODE" }

Write-Host '[2/4] Removing generated Dart/Flutter metadata' -ForegroundColor Yellow
@('.dart_tool', 'build', '.flutter-plugins', '.flutter-plugins-dependencies') | ForEach-Object {
    if (Test-Path $_) { Remove-Item $_ -Recurse -Force }
}

Write-Host '[3/4] flutter pub get' -ForegroundColor Yellow
flutter pub get
if ($LASTEXITCODE -ne 0) { throw "flutter pub get failed with exit code $LASTEXITCODE" }

Write-Host '[4/4] Running analyzer and tests' -ForegroundColor Yellow
Write-Host 'If flutter analyze crashes with the same LSP FormatException, the failure is in the local Dart analysis-server process, not a reported Dart diagnostic.'
flutter analyze --no-pub
$analyzeExit = $LASTEXITCODE

flutter test --reporter expanded
$testExit = $LASTEXITCODE

Write-Host ''
Write-Host "flutter analyze exit code: $analyzeExit"
Write-Host "flutter test exit code: $testExit"
if ($analyzeExit -ne 0 -or $testExit -ne 0) {
    Write-Warning 'One or more checks did not pass. Save the complete terminal output from the first error onward.'
    exit 1
}
Write-Host 'All checks completed successfully.' -ForegroundColor Green
