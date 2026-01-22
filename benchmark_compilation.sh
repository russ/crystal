#!/bin/bash
# Benchmark script to compare compilation speeds

set -e

echo "=== Crystal Compiler Compilation Benchmark ==="
echo "Testing parallel compilation improvements"
echo ""

# Ensure we have a clean build
make clean > /dev/null 2>&1

echo "1. Building with --release (NEW: parallel compilation, multi-module)"
echo "   Command: make release=1 threads=$(nproc)"
echo "   Started at: $(date +%H:%M:%S)"
START1=$(date +%s)
make release=1 threads=$(nproc) > /dev/null 2>&1
END1=$(date +%s)
PARALLEL_TIME=$((END1 - START1))
PARALLEL_SIZE=$(stat -f%z .build/crystal 2>/dev/null || stat -c%s .build/crystal)
echo "   Completed at: $(date +%H:%M:%S)"
echo "   Duration: ${PARALLEL_TIME}s"
echo "   Binary size: $(numfmt --to=iec $PARALLEL_SIZE)"
echo ""

# Save the parallel build binary
cp .build/crystal .build/crystal-parallel

# Clean for next build
make clean > /dev/null 2>&1

echo "2. Building with --release --single-module (OLD: sequential, single-module)"
echo "   Command: CRYSTAL_CONFIG_LIBRARY_PATH=... ./bin/crystal build --release --single-module src/compiler/crystal.cr"
echo "   Started at: $(date +%H:%M:%S)"
START2=$(date +%s)
CRYSTAL_CONFIG_BUILD_COMMIT="e16b22d92" \
CRYSTAL_CONFIG_PATH='$ORIGIN/../share/crystal/src' \
SOURCE_DATE_EPOCH="1765888459" \
CC="cc -fuse-ld=lld -fuse-ld=lld" \
CRYSTAL_CONFIG_LIBRARY_PATH='$ORIGIN/../lib/crystal' \
./bin/crystal build --release --single-module -D strict_multi_assign -D preview_overload_order \
  -Dwithout_interpreter -Dwithout_libxml2 -Dwithout_openssl -Dwithout_zlib \
  -Dpreview_mt -Dexecution_context -Duse_pcre2 \
  -o .build/crystal src/compiler/crystal.cr > /dev/null 2>&1
END2=$(date +%s)
SINGLE_TIME=$((END2 - START2))
SINGLE_SIZE=$(stat -f%z .build/crystal 2>/dev/null || stat -c%s .build/crystal)
echo "   Completed at: $(date +%H:%M:%S)"
echo "   Duration: ${SINGLE_TIME}s"
echo "   Binary size: $(numfmt --to=iec $SINGLE_SIZE)"
echo ""

# Save the single-module build binary
cp .build/crystal .build/crystal-single

echo "=== RESULTS SUMMARY ==="
echo "Parallel compilation (--release):          ${PARALLEL_TIME}s  ($(numfmt --to=iec $PARALLEL_SIZE))"
echo "Single-module compilation (--single-module): ${SINGLE_TIME}s  ($(numfmt --to=iec $SINGLE_SIZE))"
echo ""

if [ $PARALLEL_TIME -lt $SINGLE_TIME ]; then
    SPEEDUP=$(echo "scale=2; $SINGLE_TIME / $PARALLEL_TIME" | bc)
    PERCENT=$(echo "scale=1; ($SINGLE_TIME - $PARALLEL_TIME) * 100 / $SINGLE_TIME" | bc)
    echo "✓ Parallel compilation is ${SPEEDUP}x faster (${PERCENT}% improvement)"
else
    SLOWDOWN=$(echo "scale=2; $PARALLEL_TIME / $SINGLE_TIME" | bc)
    echo "✗ Parallel compilation is ${SLOWDOWN}x slower"
fi

SIZE_DIFF=$((PARALLEL_SIZE - SINGLE_SIZE))
SIZE_PERCENT=$(echo "scale=1; $SIZE_DIFF * 100 / $SINGLE_SIZE" | bc)
if [ $SIZE_DIFF -gt 0 ]; then
    echo "  Binary size increased by $(numfmt --to=iec $SIZE_DIFF) (+${SIZE_PERCENT}%)"
elif [ $SIZE_DIFF -lt 0 ]; then
    echo "  Binary size decreased by $(numfmt --to=iec ${SIZE_DIFF#-}) (${SIZE_PERCENT}%)"
else
    echo "  Binary size unchanged"
fi

echo ""
echo "CPU cores available: $(nproc)"
echo "Binaries saved as: .build/crystal-parallel and .build/crystal-single"
