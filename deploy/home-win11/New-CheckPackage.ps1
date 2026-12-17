# Build the private home-PC rehearsal package from committed source only.
# Keep the archive outside tracked paths and never replace an existing build.
$ErrorActionPreference = 'Stop'
Add-Type -AssemblyName System.IO.Compression.FileSystem
$root = (Resolve-Path (Join-Path $PSScriptRoot '../..')).Path
$revision = git -C $root rev-parse --verify HEAD
if ($LASTEXITCODE) { throw 'A committed source revision is required.' }
$build = Join-Path $PSScriptRoot 'build'
[void][IO.Directory]::CreateDirectory($build)
$name = "Top-Coffee-Windows11-Check-$($revision.Substring(0,12))"
$target = Join-Path $build "$name.zip"
$source = Join-Path $build "$name-$([guid]::NewGuid()).tmp"
$paths = @(
    'backend-skeleton/app', 'backend-skeleton/config', 'backend-skeleton/routes',
    'backend-skeleton/database/factories', 'backend-skeleton/database/migrations',
    'backend-skeleton/database/seeders', 'backend-skeleton/tests', 'backend-skeleton/tools',
    'backend-skeleton/artisan', 'backend-skeleton/bootstrap/app.php',
    'backend-skeleton/bootstrap/providers.php', 'backend-skeleton/composer.json',
    'backend-skeleton/composer.lock', 'backend-skeleton/phpunit.xml',
    'backend-skeleton/public/index.php', 'backend-skeleton/resources/views/welcome.blade.php',
    'deploy/home-win11/START-HERE.md', 'deploy/home-win11/Check-PC.ps1',
    'deploy/home-win11/check-linux.sh', 'deploy/PILOT.md', 'deploy/README.md',
    'deploy/*.py', 'deploy/*.example', 'deploy/*.config.example.json',
    'deploy/systemd', 'deploy/fail2ban/top-coffee.local'
)
if (Test-Path -LiteralPath $target) { throw "Already built: $target" }
try {
    git -C $root -c core.autocrlf=false archive --format=zip "--output=$source" $revision -- $paths
    if ($LASTEXITCODE) { throw 'Source export failed.' }
    $archive = [IO.Compression.ZipFile]::OpenRead($source)
    try {
        $files = @($archive.Entries | Where-Object { $_.Name })
        foreach ($file in $files) {
            if ($file.FullName -notmatch '(^backend-skeleton/artisan$|\.(php|py|sh|json|lock|xml|ps1|md|example|local|service|timer)$)' -or
                $file.FullName -match '(^|/)(\.\.|\.env|storage|vendor|node_modules)(/|$)') {
                throw "Review unexpected path: $($file.FullName)"
            }
        }
        $zip = [IO.Compression.ZipFile]::Open($target, [IO.Compression.ZipArchiveMode]::Create)
        try {
            foreach ($file in $files) {
                $entry = $zip.CreateEntry(($file.FullName -replace '^deploy/home-win11/', ''))
                $inputStream = $file.Open()
                try {
                    $outputStream = $entry.Open()
                    try { $inputStream.CopyTo($outputStream) } finally { $outputStream.Dispose() }
                } finally { $inputStream.Dispose() }
            }
        } finally { $zip.Dispose() }
    } finally { $archive.Dispose() }
} finally {
    if (Test-Path -LiteralPath $source) { Remove-Item -LiteralPath $source }
}
Get-FileHash -LiteralPath $target -Algorithm SHA256
