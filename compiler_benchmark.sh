#!/bin/bash
# Benchmark Crystal compiler self-compilation with different modes

set -e

echo "=== Crystal Compiler Self-Compilation Benchmark ==="
echo "CPU cores: $(nproc)"
echo "This will take approximately 20-25 minutes total"
echo ""

# Test 1: Parallel compilation (new default with --release)
echo "==== Build 1: --release (parallel, multi-module) ===="
make clean > /dev/null 2>&1
echo "Starting build at $(date '+%Y-%m-%d %H:%M:%S')"
START1=$(date +%s)
make release=1 threads=$(nproc) 2>&1 | grep -E "(Building|Finished|Error)" || true
END1=$(date +%s)
PARALLEL_TIME=$((END1 - START1))
PARALLEL_SIZE=$(stat -c%s .build/crystal)

echo ""
echo "Build 1 completed at $(date '+%Y-%m-%d %H:%M:%S')"
echo "Time: ${PARALLEL_TIME}s ($(($PARALLEL_TIME / 60))m $(($PARALLEL_TIME % 60))s)"
echo "Size: $PARALLEL_SIZE bytes ($(($PARALLEL_SIZE / 1024 / 1024))MB)"

# Save binary
cp .build/crystal .build/crystal-parallel
echo "Binary saved as: .build/crystal-parallel"
echo ""

# Test 2: Single-module compilation (old behavior)
echo "==== Build 2: --release --single-module (sequential, single-module) ===="
make clean > /dev/null 2>&1

# We need to modify the FLAGS in the Makefile temporarily for this test
# Instead, let's build directly with the crystal compiler
cp .build/crystal-parallel ./bin/crystal-bench

echo "Starting build at $(date '+%Y-%m-%d %H:%M:%S')"
START2=$(date +%s)

CRYSTAL_CONFIG_BUILD_COMMIT="e16b22d92" \
CRYSTAL_CONFIG_PATH='$ORIGIN/../share/crystal/src' \
SOURCE_DATE_EPOCH="1765888459" \
CRYSTAL_CONFIG_LIBRARY_PATH='$ORIGIN/../lib/crystal' \
./bin/crystal-bench build --release --single-module \
  -D strict_multi_assign -D preview_overload_order \
  -Dwithout_interpreter -Dwithout_libxml2 -Dwithout_openssl -Dwithout_zlib \
  -Dpreview_mt -Dexecution_context -Duse_pcre2 \
  -o .build/crystal-single \
  src/compiler/crystal.cr 2>&1 | tail -20

END2=$(date +%s)
SINGLE_TIME=$((END2 - START2))
SINGLE_SIZE=$(stat -c%s .build/crystal-single)

echo ""
echo "Build 2 completed at $(date '+%Y-%m-%d %H:%M:%S')"
echo "Time: ${SINGLE_TIME}s ($(($SINGLE_TIME / 60))m $(($SINGLE_TIME % 60))s)"
echo "Size: $SINGLE_SIZE bytes ($(($SINGLE_SIZE / 1024 / 1024))MB)"
echo ""

# Analysis
echo "============================================"
echo "               RESULTS SUMMARY               "
echo "============================================"
echo ""
printf "%-30s %10s %10s\n" "Mode" "Time" "Size"
echo "------------------------------------------------------------"
printf "%-30s %8ds %8dMB\n" "Parallel (--release)" "$PARALLEL_TIME" "$(($PARALLEL_SIZE / 1024 / 1024))"
printf "%-30s %8ds %8dMB\n" "Single-module (--single-module)" "$SINGLE_TIME" "$(($SINGLE_SIZE / 1024 / 1024))"
echo "------------------------------------------------------------"

if [ $PARALLEL_TIME -lt $SINGLE_TIME ]; then
    SAVINGS=$((SINGLE_TIME - PARALLEL_TIME))
    SPEEDUP=$(echo "scale=2; $SINGLE_TIME / $PARALLEL_TIME" | bc)
    PERCENT=$(echo "scale=1; $SAVINGS * 100 / $SINGLE_TIME" | bc)
    echo ""
    echo "✓ SPEEDUP: ${SPEEDUP}x faster with parallel compilation"
    echo "  Time saved: ${SAVINGS}s ($(($SAVINGS / 60))m $(($SAVINGS % 60))s) - ${PERCENT}% improvement"
else
    OVERHEAD=$((PARALLEL_TIME - SINGLE_TIME))
    SLOWDOWN=$(echo "scale=2; $PARALLEL_TIME / $SINGLE_TIME" | bc)
    echo ""
    echo "✗ SLOWDOWN: ${SLOWDOWN}x slower with parallel compilation"
    echo "  Extra time: ${OVERHEAD}s"
fi

SIZE_DIFF=$((PARALLEL_SIZE - SINGLE_SIZE))
ABS_SIZE_DIFF=${SIZE_DIFF#-}
PERCENT=$(echo "scale=1; $ABS_SIZE_DIFF * 100 / $SINGLE_SIZE" | bc)

echo ""
if [ $SIZE_DIFF -gt 0 ]; then
    echo "Binary size: +${SIZE_DIFF} bytes (+${PERCENT}%) larger with parallel"
elif [ $SIZE_DIFF -lt 0 ]; then
    echo "Binary size: ${SIZE_DIFF} bytes (-${PERCENT}%) smaller with parallel"
else
    echo "Binary size: identical"
fi

echo ""
echo "Saved binaries:"
echo "  - .build/crystal-parallel (parallel compilation)"
echo "  - .build/crystal-single (single-module compilation)"
