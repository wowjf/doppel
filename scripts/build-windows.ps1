$ErrorActionPreference = "Stop"
$root = Split-Path -Parent $PSScriptRoot

Write-Host "==> 1/3 Go AI Gateway testi ve Windows sidecar derlemesi"
Push-Location (Join-Path $root "ai-gateway")
try {
    go vet ./...
    if ($LASTEXITCODE -ne 0) { exit $LASTEXITCODE }
    go test ./...
    if ($LASTEXITCODE -ne 0) { exit $LASTEXITCODE }
    $binDir = Join-Path $root "src-tauri\binaries"
    New-Item -ItemType Directory -Force -Path $binDir | Out-Null
    $sidecar = Join-Path $binDir "doppel-ai-x86_64-pc-windows-msvc.exe"
    $env:CGO_ENABLED = "0"
    $env:GOOS = "windows"
    $env:GOARCH = "amd64"
    go build -trimpath -ldflags="-s -w" -o $sidecar ./cmd/doppel-ai
    if ($LASTEXITCODE -ne 0) { exit $LASTEXITCODE }
} finally {
    Pop-Location
}

Write-Host "==> 2/3 Rust biçim, test ve clippy denetimleri"
$env:PATH = "$env:USERPROFILE\.cargo\bin;$env:PATH"
Push-Location (Join-Path $root "src-tauri")
try {
    cargo fmt --check
    if ($LASTEXITCODE -ne 0) { exit $LASTEXITCODE }
    cargo test --locked
    if ($LASTEXITCODE -ne 0) { exit $LASTEXITCODE }
    cargo clippy --locked --all-targets -- -D warnings
    if ($LASTEXITCODE -ne 0) { exit $LASTEXITCODE }

    Write-Host "==> 3/3 Rust release derlemesi"
    cargo build --release --locked
    if ($LASTEXITCODE -ne 0) { exit $LASTEXITCODE }
} finally {
    Pop-Location
}

Write-Host "Windows derlemesi tamamlandı:"
Get-Item (Join-Path $root "src-tauri\target\release\doppel.exe"), (Join-Path $root "src-tauri\binaries\doppel-ai-x86_64-pc-windows-msvc.exe") | Select-Object Name, Length
