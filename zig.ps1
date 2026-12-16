$ErrorActionPreference = 'Stop'
$version = '0.17.1'
$package = "zig-x86_64-windows-$version"
$tools = Join-Path $PSScriptRoot '.tools'
$directory = Join-Path $tools $package
$zig = Join-Path $directory 'zig.exe'
$setup = $args.Count -eq 1 -and $args[0] -eq 'setup'

if ($setup -and !(Test-Path -LiteralPath $directory)) {
    $index = Invoke-RestMethod 'https://ziglang.org/download/index.json'
    $release = $index.$version.'x86_64-windows'
    $url = "https://ziglang.org/download/$version/$package.zip"
    if ($release.tarball -cne $url -or $release.shasum -cne 'b03f477a1943673e02aca0f570e8030dffd536ce1f45cbc4d3326ec31159562e') {
        throw "Indeks rilis Zig berbeda dari pin Kei untuk $package."
    }

    $stage = Join-Path $tools ([guid]::NewGuid().ToString())
    New-Item -ItemType Directory -Path $stage -Force | Out-Null
    try {
        $archive = Join-Path $stage "$package.zip"
        & curl.exe --fail --silent --show-error --location --output $archive $url
        if ($LASTEXITCODE -ne 0) { throw 'Unduhan Zig gagal.' }
        if ((Get-FileHash -LiteralPath $archive -Algorithm SHA256).Hash -ne $release.shasum) {
            throw 'SHA-256 arsip Zig tidak cocok.'
        }
        & tar.exe -xf $archive -C $stage
        if ($LASTEXITCODE -ne 0) { throw 'Ekstraksi Zig gagal.' }
        Move-Item -LiteralPath (Join-Path $stage $package) -Destination $directory
    } finally {
        Remove-Item -LiteralPath $stage -Recurse -Force
    }
}

if (!(Test-Path -LiteralPath $zig -PathType Leaf)) {
    throw 'Compiler lokal Kei belum tersedia. Jalankan .\zig.ps1 setup.'
}
$actual = & $zig version
if ($LASTEXITCODE -ne 0 -or $actual -cne $version) {
    throw "Kei membutuhkan Zig $version, versi yang ditemukan: $actual"
}
if ($setup) {
    Write-Output "Zig $actual : $zig"
    exit 0
}
& $zig @args
exit $LASTEXITCODE
