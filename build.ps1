# Builds dist\GuildBankshui-<version>.zip with a GuildBankshui\ folder inside, ready to extract into Interface\AddOns.
# The version comes from the .toc file. Zip entries use forward slashes (Compress-Archive on PowerShell 5.1 writes
# backslashes, which some extractors turn into flat file names).
$ErrorActionPreference = 'Stop'
$root = $PSScriptRoot
$name = 'GuildBankshui'
$files = @('GuildBankshui.toc', 'Layout.lua', 'Categories.lua', 'GuildBankshui.lua', 'Images/Bank.blp', 'Images/Clear.blp', 'Images/EmptySlot.blp', 'Images/Info.blp', 'Images/Search.blp', 'README.md', 'CHANGELOG.md', 'LICENSE')

$toc = Get-Content (Join-Path $root "$name.toc")
$version = ($toc | Where-Object { $_ -match '^## Version:\s*(.+)$' } | ForEach-Object { $Matches[1].Trim() }) | Select-Object -First 1
if (-not $version) { throw 'No "## Version:" line in the .toc file.' }

$dist = Join-Path $root 'dist'
New-Item -ItemType Directory -Force $dist | Out-Null
$zipPath = Join-Path $dist "$name-$version.zip"
if (Test-Path $zipPath) { Remove-Item $zipPath -Force }

Add-Type -AssemblyName System.IO.Compression
Add-Type -AssemblyName System.IO.Compression.FileSystem
$zip = [System.IO.Compression.ZipFile]::Open($zipPath, [System.IO.Compression.ZipArchiveMode]::Create)
try {
    foreach ($file in $files) {
        $source = Join-Path $root $file
        if (-not (Test-Path $source)) { throw "Missing file: $file" }
        [System.IO.Compression.ZipFileExtensions]::CreateEntryFromFile($zip, $source, "$name/$file", [System.IO.Compression.CompressionLevel]::Optimal) | Out-Null
    }
} finally {
    $zip.Dispose()
}

Write-Output $zipPath
