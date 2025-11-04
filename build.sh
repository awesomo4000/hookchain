#!/usr/bin/env bash
# Build script for HookChain using Zig
# Works on macOS, Linux, and Windows (Git Bash/WSL)

set -e  # Exit on error

echo "========================================"
echo " HookChain - Zig Cross-Platform Build"
echo "========================================"
echo

# Check if Zig is installed
if ! command -v zig &> /dev/null; then
    echo "ERROR: Zig not found in PATH"
    echo "Please install Zig 0.15.2 from https://ziglang.org/"
    exit 1
fi

echo "✓ Found Zig $(zig version)"

# Check if NASM is installed
if ! command -v nasm &> /dev/null; then
    echo "ERROR: NASM not found in PATH"
    echo "Please install NASM:"
    echo "  macOS:  brew install nasm"
    echo "  Linux:  sudo apt install nasm"
    echo "  Windows: choco install nasm"
    exit 1
fi

echo "✓ Found NASM $(nasm -v | head -n1)"
echo

# Determine optimization level (default to ReleaseFast)
OPTIMIZE="${1:-ReleaseFast}"

echo "[1/1] Building with Zig (optimization: $OPTIMIZE)..."
zig build -Doptimize="$OPTIMIZE"

echo
echo "========================================"
echo " Build successful!"
echo "========================================"
echo
echo "Output files:"
echo "  - zig-out/bin/HookChain.exe"
echo "  - zig-out/bin/hookchain_finder64.exe"
echo
echo "Usage: ./zig-out/bin/HookChain.exe <PID>"
echo
