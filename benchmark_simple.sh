#!/bin/bash
# Simple benchmark script to compare compilation speeds

set -e

echo "=== Crystal Compiler Compilation Benchmark ==="
echo "CPU cores: $(nproc)"
echo ""

# Ensure we have a clean build
echo "Cleaning..."
make clean > /dev/null 2>&1

echo ""
echo "1. Building with --release (parallel compilation)..."
START1=$(date +%s)
time make release=1 threads=$(nproc) 2>&1 | tail -20
END1=$(date +%s)
PARALLEL_TIME=$((END1 - START1))
PARALLEL_SIZE=$(stat -c%s .build/crystal)
echo "Parallel build time: ${PARALLEL_TIME}s"
echo "Binary size: $PARALLEL_SIZE bytes"

# Save the parallel build
cp .build/crystal .build/crystal-parallel
cp .build/crystal ./bin/crystal-test

echo ""
echo "Cleaning for next build..."
make clean > /dev/null 2>&1

echo ""
echo "2. Building with --release --single-module (single module)..."
START2=$(date +%s)
./bin/crystal-test build --release --single-module \
  -D strict_multi_assign -D preview_overload_order \
  -Dwithout_interpreter -Dwithout_libxml2 -Dwithout_openssl -Dwithout_zlib \
  -Dpreview_mt -Dexecution_context -Duse_pcre2 \
  -o .build/crystal src/compiler/crystal.cr 2>&1 | tail -20
END2=$(date +%s)
SINGLE_TIME=$((END2 - START2))
SINGLE_SIZE=$(stat -c%s .build/crystal)
echo "Single-module build time: ${SINGLE_TIME}s"
echo "Binary size: $SINGLE_SIZE bytes"

# Save the single-module build
cp .build/crystal .build/crystal-single

echo ""
echo "=== RESULTS ==="
echo "Parallel (--release):            ${PARALLEL_TIME}s  ($PARALLEL_SIZE bytes)"
echo "Single-module (--single-module): ${SINGLE_TIME}s  ($SINGLE_SIZE bytes)"
echo ""

if [ $PARALLEL_TIME -lt $SINGLE_TIME ]; then
    SPEEDUP=$(echo "scale=2; $SINGLE_TIME / $PARALLEL_TIME" | bc)
    SAVINGS=$((SINGLE_TIME - PARALLEL_TIME))
    PERCENT=$(echo "scale=1; $SAVINGS * 100 / $SINGLE_TIME" | bc)
    echo "✓ Parallel is ${SPEEDUP}x faster (saves ${SAVINGS}s, ${PERCENT}% improvement)"
else
    SLOWDOWN=$(echo "scale=2; $PARALLEL_TIME / $SINGLE_TIME" | bc)
    OVERHEAD=$((PARALLEL_TIME - SINGLE_TIME))
    echo "✗ Parallel is ${SLOWDOWN}x slower (${OVERHEAD}s overhead)"
fi

SIZE_DIFF=$((PARALLEL_SIZE - SINGLE_SIZE))
if [ $SIZE_DIFF -gt 0 ]; then
    PERCENT=$(echo "scale=1; $SIZE_DIFF * 100 / $SINGLE_SIZE" | bc)
    echo "  Size increased by $SIZE_DIFF bytes (+${PERCENT}%)"
elif [ $SIZE_DIFF -lt 0 ]; then
    PERCENT=$(echo "scale=1; ${SIZE_DIFF#-} * 100 / $SINGLE_SIZE" | bc)
    echo "  Size decreased by ${SIZE_DIFF#-} bytes (-${PERCENT}%)"
else
    echo "  Size unchanged"
fi

echo ""
echo "Binaries saved: .build/crystal-parallel and .build/crystal-single"
