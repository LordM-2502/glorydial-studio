$ErrorActionPreference = "Stop"

python -c "import struct, sys; assert sys.version_info[:2] == (3, 10) and struct.calcsize('P') * 8 == 32, 'Use 32-bit Python 3.10'"
if ($LASTEXITCODE -ne 0) {
    throw "A 32-bit Python 3.10 installation is required."
}

python -m pip install -r requirements-build-x86.txt
if ($LASTEXITCODE -ne 0) {
    throw "Could not install the Windows x86 build dependencies."
}

python -m pytest -q tests/test_ui_smoke.py -k test_main_window_constructs
if ($LASTEXITCODE -ne 0) {
    throw "The GUI smoke test failed."
}

python -m PyInstaller --noconfirm --clean --onefile --windowed `
    --name GloryDialStudio `
    --add-data "glorydial/resources;glorydial/resources" `
    main.py
if ($LASTEXITCODE -ne 0) {
    throw "PyInstaller failed to build the executable."
}

$exePath = Join-Path $PSScriptRoot "dist\GloryDialStudio.exe"
$exe = [System.IO.File]::ReadAllBytes($exePath)
$peOffset = [System.BitConverter]::ToInt32($exe, 0x3c)
if ($peOffset -lt 0 -or $peOffset + 6 -gt $exe.Length) {
    throw "The generated file is not a valid Windows executable."
}

$machine = [System.BitConverter]::ToUInt16($exe, $peOffset + 4)
if ($machine -ne 0x014c) {
    throw "The generated executable is not 32-bit x86."
}

Write-Host "Built 32-bit executable: $exePath"
