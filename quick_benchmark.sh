#!/bin/bash
# Quick benchmark for smaller test program

set -e

echo "=== Quick Compilation Benchmark ==="
echo "Test program: benchmark_test.cr"
echo "CPU cores: $(nproc)"
echo ""

# Build compiler first if needed
if [ ! -f .build/crystal ]; then
    echo "Building compiler..."
    make > /dev/null 2>&1
fi

COMPILER=./.build/crystal

echo "Running 3 iterations for each mode..."
echo ""

# Warm up
echo "Warm-up run..."
$COMPILER build --release -o /tmp/bench_test benchmark_test.cr > /dev/null 2>&1
rm -f /tmp/bench_test

echo ""
echo "=== Testing --release (parallel, multi-module) ==="
PARALLEL_TIMES=()
for i in 1 2 3; do
    echo -n "Run $i: "
    START=$(date +%s%N)
    $COMPILER build --release -o /tmp/bench_parallel benchmark_test.cr 2>&1 > /dev/null
    END=$(date +%s%N)
    TIME=$(( (END - START) / 1000000 ))
    PARALLEL_TIMES+=($TIME)
    echo "${TIME}ms"
    rm -f /tmp/bench_parallel
done

echo ""
echo "=== Testing --release --single-module (sequential, single-module) ==="
SINGLE_TIMES=()
for i in 1 2 3; do
    echo -n "Run $i: "
    START=$(date +%s%N)
    $COMPILER build --release --single-module -o /tmp/bench_single benchmark_test.cr 2>&1 > /dev/null
    END=$(date +%s%N)
    TIME=$(( (END - START) / 1000000 ))
    SINGLE_TIMES+=($TIME)
    echo "${TIME}ms"
    rm -f /tmp/bench_single
done

# Calculate averages
PARALLEL_AVG=0
for t in "${PARALLEL_TIMES[@]}"; do
    PARALLEL_AVG=$((PARALLEL_AVG + t))
done
PARALLEL_AVG=$((PARALLEL_AVG / 3))

SINGLE_AVG=0
for t in "${SINGLE_TIMES[@]}"; do
    SINGLE_AVG=$((SINGLE_AVG + t))
done
SINGLE_AVG=$((SINGLE_AVG / 3))

echo ""
echo "=== RESULTS ==="
echo "Parallel average:      ${PARALLEL_AVG}ms"
echo "Single-module average: ${SINGLE_AVG}ms"
echo ""

if [ $PARALLEL_AVG -lt $SINGLE_AVG ]; then
    SAVINGS=$((SINGLE_AVG - PARALLEL_AVG))
    SPEEDUP=$(echo "scale=2; $SINGLE_AVG / $PARALLEL_AVG" | bc)
    PERCENT=$(echo "scale=1; $SAVINGS * 100 / $SINGLE_AVG" | bc)
    echo "✓ Parallel is ${SPEEDUP}x faster (saves ${SAVINGS}ms, ${PERCENT}% improvement)"
else
    OVERHEAD=$((PARALLEL_AVG - SINGLE_AVG))
    SLOWDOWN=$(echo "scale=2; $PARALLEL_AVG / $SINGLE_AVG" | bc)
    PERCENT=$(echo "scale=1; $OVERHEAD * 100 / $SINGLE_AVG" | bc)
    echo "⚠ Parallel is ${SLOWDOWN}x slower (+${OVERHEAD}ms, +${PERCENT}%)"
    echo "  Note: Parallel benefits are most visible with larger codebases"
fi

# Now test binary sizes
echo ""
echo "=== Binary Size Comparison ==="
$COMPILER build --release -o /tmp/bench_parallel benchmark_test.cr > /dev/null 2>&1
$COMPILER build --release --single-module -o /tmp/bench_single benchmark_test.cr > /dev/null 2>&1

PAR_SIZE=$(stat -c%s /tmp/bench_parallel)
SINGLE_SIZE=$(stat -c%s /tmp/bench_single)

echo "Parallel binary:      $PAR_SIZE bytes"
echo "Single-module binary: $SINGLE_SIZE bytes"

SIZE_DIFF=$((PAR_SIZE - SINGLE_SIZE))
if [ $SIZE_DIFF -gt 0 ]; then
    PERCENT=$(echo "scale=1; $SIZE_DIFF * 100 / $SINGLE_SIZE" | bc)
    echo "Size difference: +$SIZE_DIFF bytes (+${PERCENT}%)"
elif [ $SIZE_DIFF -lt 0 ]; then
    PERCENT=$(echo "scale=1; ${SIZE_DIFF#-} * 100 / $SINGLE_SIZE" | bc)
    echo "Size difference: $SIZE_DIFF bytes (-${PERCENT}%)"
else
    echo "Size difference: 0 bytes (identical)"
fi

rm -f /tmp/bench_parallel /tmp/bench_single
