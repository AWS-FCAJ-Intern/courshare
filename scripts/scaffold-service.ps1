param(
    [Parameter(Mandatory = $true)][string]$Name,
    [Parameter(Mandatory = $true)][int]$Port,
    [Parameter(Mandatory = $true)][string]$DbName,
    [Parameter(Mandatory = $true)][string]$Package
)

$root = Split-Path -Parent (Split-Path -Parent $PSScriptRoot)
$dir = Join-Path $root $Name
$pkgPath = $Package.Replace('.', '/')
$javaDir = Join-Path $dir "src/main/java/$pkgPath"
$testDir = Join-Path $dir "src/test/java/$pkgPath"
$resDir = Join-Path $dir "src/main/resources"
$prismaDir = Join-Path $dir "prisma/migrations/20260101000000_init"

New-Item -ItemType Directory -Force -Path $javaDir, $testDir, $resDir, $prismaDir | Out-Null
New-Item -ItemType Directory -Force -Path (Join-Path $javaDir "config"), (Join-Path $javaDir "domain"), (Join-Path $javaDir "application"), (Join-Path $javaDir "api") | Out-Null

Write-Host "Scaffolded $Name at $dir"
