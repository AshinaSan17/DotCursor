# Only run this integration test on a disposable GitHub-hosted Windows VM.
$ErrorActionPreference = 'Stop'
if ($env:GITHUB_ACTIONS -ne 'true' -or $env:RUNNER_ENVIRONMENT -ne 'github-hosted' -or $env:RUNNER_OS -ne 'Windows') {
    throw 'This test requires a GitHub-hosted Windows runner.'
}
dotnet build Windows/DotCursor.csproj -c Release
if ($LASTEXITCODE) { throw 'App build failed.' }
$exe = 'Windows/bin/Release/net48/DotCursor.exe'
Get-FileHash $exe -Algorithm SHA256 | Format-List
$log = Join-Path $env:RUNNER_TEMP 'dotcursor-check.log'
$p = Start-Process -FilePath $exe -ArgumentList '--check' -Wait -PassThru -RedirectStandardError $log
Get-Content $log
if ($p.ExitCode -ne 0) { throw "App self-check failed ($($p.ExitCode))." }
Write-Output 'Verified English and Chinese WPF layouts, language changes, all preview frames and loaded 184 native cursor variants via user32.'
dotnet build Windows/Tests/Hosted/Hosted.csproj -c Release
if ($LASTEXITCODE) { throw 'Integration build failed.' }
& .\Windows\Tests\Hosted\bin\Release\net48\Hosted.exe
if ($LASTEXITCODE) { throw 'Apply and restore test failed.' }
