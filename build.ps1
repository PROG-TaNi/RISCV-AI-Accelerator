# ============================================================================
# RISC-V Single Cycle Processor with Memory-Mapped AI Accelerator
# PowerShell Build Script for Windows
# ============================================================================

param(
    [Parameter(Position=0)]
    [string]$Target = "help",
    
    [Parameter()]
    [string]$Module = "",
    
    [Parameter()]
    [string]$Program = "test_dot_product"
)

# Auto-add Icarus Verilog path if installed at C:\iverilog\bin
if (Test-Path "C:\iverilog\bin\iverilog.exe") {
    $env:PATH = "C:\iverilog\bin;" + $env:PATH
}

# Tool Configuration
$IVERILOG = "iverilog"
$VVP = "vvp"
$GTKWAVE = "gtkwave"
$PYTHON = "python"

# Directory Paths
$RTL_DIR = "rtl"
$TB_DIR = "tb"
$SIM_DIR = "sim"
$SW_DIR = "software"
$DOC_DIR = "docs"

# Compiler Flags
$IVERILOG_FLAGS = @("-g2012", "-Wall")

# Create output directories if they don't exist
if (-not (Test-Path $SIM_DIR)) { New-Item -ItemType Directory -Path $SIM_DIR | Out-Null }

# ============================================================================
# Helper Functions
# ============================================================================

function Test-CommandExists {
    param([string]$Command)
    try {
        $null = Get-Command $Command -ErrorAction Stop
        return $true
    } catch {
        return $false
    }
}

# ============================================================================
# Target: Help
# ============================================================================

function Show-Help {
    Write-Host "========================================" -ForegroundColor Cyan
    Write-Host "RISC-V Processor Build System" -ForegroundColor Cyan
    Write-Host "========================================" -ForegroundColor Cyan
    Write-Host ""
    Write-Host "Setup:" -ForegroundColor Yellow
    Write-Host "  .\build.ps1 verify_tools       - Check toolchain installation"
    Write-Host ""
    Write-Host "Module Testing:" -ForegroundColor Yellow
    Write-Host "  .\build.ps1 test -Module NAME  - Test individual module"
    Write-Host "  .\build.ps1 sim -Module NAME   - Test module and open waveform"
    Write-Host "  .\build.ps1 test_all_units     - Run all unit tests"
    Write-Host ""
    Write-Host "Integration Testing:" -ForegroundColor Yellow
    Write-Host "  .\build.ps1 test_integration   - Run full system test"
    Write-Host "  .\build.ps1 test_integration -Program name - Run with specific program"
    Write-Host ""
    Write-Host "Software Tools:" -ForegroundColor Yellow
    Write-Host "  .\build.ps1 asm -Program name  - Assemble program to hex"
    Write-Host ""
    Write-Host "Utilities:" -ForegroundColor Yellow
    Write-Host "  .\build.ps1 clean              - Remove build artifacts"
    Write-Host "  .\build.ps1 clean_all          - Remove all generated files"
    Write-Host "  .\build.ps1 list_modules       - List available modules"
    Write-Host ""
}

# ============================================================================
# Target: Verify Tools
# ============================================================================

function Verify-Toolchain {
    Write-Host "========================================" -ForegroundColor Cyan
    Write-Host "Verifying Toolchain" -ForegroundColor Cyan
    Write-Host "========================================" -ForegroundColor Cyan
    
    $allFound = $true
    
    # Check Icarus Verilog
    Write-Host -NoNewline "Checking for Icarus Verilog... "
    if (Test-CommandExists $IVERILOG) {
        Write-Host "FOUND" -ForegroundColor Green
        $version = & $IVERILOG -V 2>&1 | Select-Object -First 1
        Write-Host "  Version: $version" -ForegroundColor Gray
    } else {
        Write-Host "NOT FOUND" -ForegroundColor Red
        Write-Host "  Install from: http://bleyer.org/icarus/" -ForegroundColor Red
        $allFound = $false
    }
    
    # Check VVP
    Write-Host -NoNewline "Checking for VVP simulator... "
    if (Test-CommandExists $VVP) {
        Write-Host "FOUND" -ForegroundColor Green
    } else {
        Write-Host "NOT FOUND" -ForegroundColor Red
        $allFound = $false
    }
    
    # Check GTKWave (optional)
    Write-Host -NoNewline "Checking for GTKWave... "
    if (Test-CommandExists $GTKWAVE) {
        Write-Host "FOUND" -ForegroundColor Green
    } else {
        Write-Host "NOT FOUND (optional)" -ForegroundColor Yellow
    }
    
    # Check Python
    Write-Host -NoNewline "Checking for Python 3... "
    if (Test-CommandExists $PYTHON) {
        Write-Host "FOUND" -ForegroundColor Green
        $version = & $PYTHON --version 2>&1
        Write-Host "  Version: $version" -ForegroundColor Gray
    } else {
        Write-Host "NOT FOUND" -ForegroundColor Red
        $allFound = $false
    }
    
    Write-Host ""
    if ($allFound) {
        Write-Host "All required tools found!" -ForegroundColor Green
        return $true
    } else {
        Write-Host "Some required tools are missing" -ForegroundColor Red
        return $false
    }
}

# ============================================================================
# Target: Test Module
# ============================================================================

function Test-SingleModule {
    param([string]$ModuleName)
    
    if ([string]::IsNullOrWhiteSpace($ModuleName)) {
        Write-Host "Error: Module name is required. Usage: .\build.ps1 test -Module <name>" -ForegroundColor Red
        return $false
    }
    
    $rtlFile = "$RTL_DIR\$ModuleName.sv"
    $tbFile = "$TB_DIR\tb_$ModuleName.sv"
    $outVvp = "$SIM_DIR\tb_$ModuleName.vvp"
    
    if (-not (Test-Path $rtlFile)) {
        Write-Host "Error: RTL file $rtlFile not found" -ForegroundColor Red
        return $false
    }
    if (-not (Test-Path $tbFile)) {
        Write-Host "Error: Testbench file $tbFile not found" -ForegroundColor Red
        return $false
    }
    
    $allRtl = Get-ChildItem -Path $RTL_DIR -Filter "*.sv" | ForEach-Object { $_.FullName }
    Write-Host "Compiling $ModuleName..." -ForegroundColor Cyan
    & $IVERILOG $IVERILOG_FLAGS -o $outVvp -I $RTL_DIR $allRtl $tbFile
    if ($LASTEXITCODE -ne 0) {
        Write-Host "Compilation failed for $ModuleName" -ForegroundColor Red
        return $false
    }
    
    Write-Host "Simulating $ModuleName..." -ForegroundColor Cyan
    & $VVP $outVvp
    if ($LASTEXITCODE -ne 0) {
        Write-Host "Simulation failed for $ModuleName" -ForegroundColor Red
        return $false
    }
    
    Write-Host "Module $ModuleName test completed successfully" -ForegroundColor Green
    return $true
}

# ============================================================================
# Target: Test All Units
# ============================================================================

function Test-AllUnits {
    Write-Host "========================================" -ForegroundColor Cyan
    Write-Host "Running All Module Unit Tests" -ForegroundColor Cyan
    Write-Host "========================================" -ForegroundColor Cyan
    
    $tbFiles = Get-ChildItem -Path $TB_DIR -Filter "tb_*.sv" | Where-Object { $_.Name -ne "tb_system_top.sv" -and $_.Name -ne "tb_riscv_core.sv" -and $_.Name -ne "tb_random.sv" }
    $passed = 0
    $total = 0
    
    foreach ($tb in $tbFiles) {
        $moduleName = $tb.BaseName.Substring(3)
        $total++
        Write-Host ""
        Write-Host "--- Testing Module: $moduleName ---" -ForegroundColor Yellow
        $res = Test-SingleModule -ModuleName $moduleName
        if ($res) { $passed++ }
    }
    
    Write-Host ""
    Write-Host "========================================" -ForegroundColor Cyan
    $statusColor = if ($passed -eq $total) { "Green" } else { "Red" }
    Write-Host "Unit Test Summary: $passed / $total Passed" -ForegroundColor $statusColor
    Write-Host "========================================" -ForegroundColor Cyan
}

# ============================================================================
# Target: Test Integration
# ============================================================================

function Test-Integration {
    param([string]$ProgName)
    
    Write-Host "========================================" -ForegroundColor Cyan
    Write-Host "Running System Integration Test: $ProgName" -ForegroundColor Cyan
    Write-Host "========================================" -ForegroundColor Cyan
    
    $outVvp = "$SIM_DIR\tb_system_top.vvp"
    $allRtl = Get-ChildItem -Path $RTL_DIR -Filter "*.sv" | ForEach-Object { $_.FullName }
    $tbFile = "$TB_DIR\tb_system_top.sv"
    
    if (-not (Test-Path $tbFile)) {
        Write-Host "Error: Integration testbench $tbFile not found" -ForegroundColor Red
        return $false
    }
    
    Write-Host "Compiling top-level SoC and testbench..." -ForegroundColor Cyan
    & $IVERILOG $IVERILOG_FLAGS -o $outVvp -I $RTL_DIR $allRtl $tbFile
    if ($LASTEXITCODE -ne 0) {
        Write-Host "Integration compilation failed" -ForegroundColor Red
        return $false
    }
    
    Write-Host "Simulating top-level SoC..." -ForegroundColor Cyan
    & $VVP $outVvp
    if ($LASTEXITCODE -ne 0) {
        Write-Host "Integration simulation failed" -ForegroundColor Red
        return $false
    }
    
    Write-Host "Integration test completed successfully!" -ForegroundColor Green
    return $true
}

# ============================================================================
# Target: List Modules
# ============================================================================

function List-Modules {
    Write-Host "========================================" -ForegroundColor Cyan
    Write-Host "Available RTL Modules" -ForegroundColor Cyan
    Write-Host "========================================" -ForegroundColor Cyan
    
    if (Test-Path $RTL_DIR) {
        $modules = Get-ChildItem -Path $RTL_DIR -Filter "*.sv" | ForEach-Object { $_.BaseName }
        if ($modules) {
            $modules | ForEach-Object { Write-Host "  $_" -ForegroundColor Cyan }
        } else {
            Write-Host "  No modules found" -ForegroundColor Yellow
        }
    } else {
        Write-Host "  RTL directory not found" -ForegroundColor Yellow
    }
}

# ============================================================================
# Target: Clean
# ============================================================================

function Clean-Sim {
    Write-Host "Cleaning simulation artifacts..." -ForegroundColor Yellow
    if (Test-Path $SIM_DIR) {
        Remove-Item -Path "$SIM_DIR\*.vvp" -ErrorAction SilentlyContinue
        Remove-Item -Path "$SIM_DIR\*.vcd" -ErrorAction SilentlyContinue
        Remove-Item -Path "$SIM_DIR\*.hex" -ErrorAction SilentlyContinue
        Remove-Item -Path "$SIM_DIR\*.log" -ErrorAction SilentlyContinue
    }
    Write-Host "Cleaned" -ForegroundColor Green
}

function Clean-AllFiles {
    Write-Host "Removing all generated files..." -ForegroundColor Yellow
    if (Test-Path $SIM_DIR) {
        Remove-Item -Path $SIM_DIR -Recurse -Force
    }
    Write-Host "All clean" -ForegroundColor Green
}

# ============================================================================
# Main Script Logic
# ============================================================================

function Test-Random {
    Write-Host "========================================" -ForegroundColor Cyan
    Write-Host "Running Constrained-Random Verification Test" -ForegroundColor Cyan
    Write-Host "========================================" -ForegroundColor Cyan
    $outVvp = "$SIM_DIR\tb_random.vvp"
    $allRtl = Get-ChildItem -Path $RTL_DIR -Filter "*.sv" | ForEach-Object { $_.FullName }
    $tbFile = "$TB_DIR\tb_random.sv"
    & $IVERILOG $IVERILOG_FLAGS -o $outVvp -I $RTL_DIR $allRtl $tbFile
    if ($LASTEXITCODE -ne 0) { return $false }
    & $VVP $outVvp
}

switch ($Target.ToLower()) {
    "help" { Show-Help }
    "verify_tools" { Verify-Toolchain }
    "list_modules" { List-Modules }
    "test" { Test-SingleModule -ModuleName $Module }
    "test_all_units" { Test-AllUnits }
    "test_integration" { Test-Integration -ProgName $Program }
    "test_random" { Test-Random }
    "clean" { Clean-Sim }
    "clean_all" { Clean-AllFiles }
    default {
        Write-Host "Unknown target: $Target" -ForegroundColor Red
        Show-Help
    }
}
