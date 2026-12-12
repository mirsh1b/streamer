# CUDA 12.8 Update 1 compiler/runtime archives, without installer or driver.
param([Parameter(Mandatory=$true)][string]$Destination)
$ErrorActionPreference = 'Stop'
$base = 'https://developer.download.nvidia.com/compute/cuda/redist'
# NVIDIA redistrib_12.8.1.json: exact windows-x86_64 archives and SHA-256.
$packages = @(
    @{ Path='cuda_nvcc/windows-x86_64/cuda_nvcc-windows-x86_64-12.8.93-archive.zip'; SHA='9fdc70b4271ed9aad4d64cd7076a7d96ec36512d074b9995fe638de669197391' },
    @{ Path='cuda_cudart/windows-x86_64/cuda_cudart-windows-x86_64-12.8.90-archive.zip'; SHA='4a39058fd8519444a81cfc7ae055d136f48d1a31ffa41ae255b35b2edd61e13b' },
    @{ Path='cuda_cccl/windows-x86_64/cuda_cccl-windows-x86_64-12.8.90-archive.zip'; SHA='bd8548fa1ae82f92910bebc3079e14bd58c5a92aa64596d46bd610a478cb39d7' }
)
$root = [IO.Path]::GetFullPath($Destination)
if (Test-Path -LiteralPath $root) { throw 'Choose a new toolkit directory' }
$stage = "$root-staging-$([Guid]::NewGuid().ToString('N'))"
New-Item -ItemType Directory -Force $stage, "$stage/toolkit" | Out-Null
try {
    foreach ($package in $packages) {
        $archive = Join-Path $stage ([IO.Path]::GetFileName($package.Path))
        curl.exe --fail --location --retry 3 --connect-timeout 30 --max-time 600 --output $archive "$base/$($package.Path)"
        if ($LASTEXITCODE -ne 0) { throw "Download failed: $($package.Path)" }
        if ((Get-FileHash -LiteralPath $archive -Algorithm SHA256).Hash -ne $package.SHA) {
            throw "Archive SHA-256 mismatch: $($package.Path)"
        }
        $extract = Join-Path $stage ([IO.Path]::GetFileNameWithoutExtension($archive))
        Expand-Archive -LiteralPath $archive -DestinationPath $extract
        $dirs = @(Get-ChildItem -LiteralPath $extract -Directory)
        if ($dirs.Count -ne 1) { throw "Unexpected archive layout: $archive" }
        foreach ($entry in Get-ChildItem -LiteralPath $dirs[0].FullName -Force) {
            if ($entry.Name -in @('bin','include','lib','nvvm','libdevice','extras','targets')) {
                Copy-Item -LiteralPath $entry.FullName -Destination "$stage/toolkit" -Recurse -Force
            }
        }
        # Preserve the individual licenses, without overwriting another package.
        $licenses = Join-Path "$stage/toolkit" 'licenses'
        New-Item -ItemType Directory -Force $licenses | Out-Null
        foreach ($license in Get-ChildItem -LiteralPath $dirs[0].FullName -File | Where-Object { $_.Name -match 'license' }) {
            Copy-Item -LiteralPath $license.FullName -Destination (Join-Path $licenses "$([IO.Path]::GetFileNameWithoutExtension($archive))-$($license.Name)")
        }
        Remove-Item -LiteralPath $archive -Force
        Remove-Item -LiteralPath $extract -Recurse -Force
    }
    foreach ($relative in @('bin/nvcc.exe','include/cuda_runtime.h','lib/x64/cudart_static.lib','nvvm/libdevice/libdevice.10.bc')) {
        if (!(Test-Path -LiteralPath "$stage/toolkit/$relative" -PathType Leaf)) { throw "Toolkit file missing: $relative" }
    }
    Move-Item -LiteralPath "$stage/toolkit" -Destination $root
    & "$root/bin/nvcc.exe" --version
    if ($LASTEXITCODE -ne 0) { throw 'nvcc executable failed' }
} finally {
    if (Test-Path -LiteralPath $stage) { Remove-Item -LiteralPath $stage -Recurse -Force }
}
if ($env:GITHUB_ENV) {
    "CUDA_PATH=$root" >> $env:GITHUB_ENV
    "CUDACXX=$root/bin/nvcc.exe" >> $env:GITHUB_ENV
}
if ($env:GITHUB_PATH) { "$root/bin" >> $env:GITHUB_PATH }
