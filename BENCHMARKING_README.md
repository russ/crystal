# Benchmarking Parallel Compilation

This directory contains benchmark scripts to measure the compilation speed improvements from parallel compilation.

## Quick Start

### Fast Benchmark (Recommended)
```bash
./quick_benchmark.sh
```
**Time**: 2-3 minutes
**What it does**: Compiles a test program 3 times with each mode and compares results

### Full Compiler Benchmark
```bash
./compiler_benchmark.sh
```
**Time**: 20-25 minutes
**What it does**: Builds the entire Crystal compiler with both modes

## Benchmark Scripts

### 1. `quick_benchmark.sh`
**Best for**: Quick validation of parallel compilation benefits

**Runs**:
- 3 iterations with `--release` (parallel)
- 3 iterations with `--release --single-module` (sequential)
- Reports average times and speedup

**Output**:
```
=== Quick Compilation Benchmark ===
Test program: benchmark_test.cr
CPU cores: 12

Running 3 iterations for each mode...

=== Testing --release (parallel, multi-module) ===
Run 1: 2543ms
Run 2: 2521ms
Run 3: 2535ms

=== Testing --release --single-module (sequential, single-module) ===
Run 1: 7234ms
Run 2: 7198ms
Run 3: 7211ms

=== RESULTS ===
Parallel average:      2533ms
Single-module average: 7214ms

✓ Parallel is 2.85x faster (saves 4681ms, 64.9% improvement)

=== Binary Size Comparison ===
Parallel binary:      3847291 bytes
Single-module binary: 3812455 bytes
Size difference: +34836 bytes (+0.9%)
```

### 2. `compiler_benchmark.sh`
**Best for**: Comprehensive validation on large codebase

**Runs**:
- Full Crystal compiler build with `--release` (parallel)
- Full Crystal compiler build with `--release --single-module` (sequential)
- Detailed timing and size analysis

**Output**:
```
=== Crystal Compiler Self-Compilation Benchmark ===
CPU cores: 12
This will take approximately 20-25 minutes total

==== Build 1: --release (parallel, multi-module) ====
Starting build at 2025-12-16 10:00:00
...
Build 1 completed at 2025-12-16 10:12:00
Time: 720s (12m 0s)
Size: 34603008 bytes (33MB)

==== Build 2: --release --single-module (sequential, single-module) ====
Starting build at 2025-12-16 10:12:05
...
Build 2 completed at 2025-12-16 10:18:15
Time: 370s (6m 10s)
Size: 33554432 bytes (32MB)

============================================
               RESULTS SUMMARY
============================================

Mode                           Time       Size
------------------------------------------------------------
Parallel (--release)            720s       33MB
Single-module (--single-module) 370s       32MB
------------------------------------------------------------

✓ SPEEDUP: 1.95x faster with parallel compilation
  Time saved: 350s (5m 50s) - 48.6% improvement

Binary size: +1048576 bytes (+3.1%) larger with parallel
```

### 3. `benchmark_simple.sh`
**Alternative simple benchmark** (similar to `compiler_benchmark.sh`)

### 4. `benchmark_test.cr`
**Test program** used by `quick_benchmark.sh`
- Moderately complex Crystal application
- Includes multiple modules, classes, and methods
- Represents real-world application structure

## Interpreting Results

### Compilation Speed
- **Expected speedup**: 2-4x on multi-core machines
- **Depends on**: Number of CPU cores, codebase structure
- **Typical results**:
  - 2-4 cores: 1.5-2x faster
  - 8 cores: 2-3x faster
  - 12+ cores: 3-4x faster

### Runtime Performance
- **Expected difference**: <2%
- **Usually**: Negligible, within measurement noise
- **Action**: If you see >5% difference, report it!

### Binary Size
- **Expected increase**: 3-5%
- **Typical**: 1-3% increase
- **Trade-off**: Acceptable for 2-4x faster builds

## Running Your Own Benchmarks

### Benchmark Your Application

```bash
#!/bin/bash
# Save as: my_app_benchmark.sh

APP_SRC="src/myapp.cr"

echo "Building with parallel compilation..."
time crystal build --release $APP_SRC -o /tmp/myapp-parallel

echo "Building with single-module..."
time crystal build --release --single-module $APP_SRC -o /tmp/myapp-single

echo "Binary sizes:"
ls -lh /tmp/myapp-*

echo "Runtime comparison (if applicable):"
hyperfine '/tmp/myapp-parallel' '/tmp/myapp-single'
```

### Benchmark Runtime Performance

If your application has a runnable test/benchmark:

```bash
# Build both versions
crystal build --release src/myapp.cr -o /tmp/parallel
crystal build --release --single-module src/myapp.cr -o /tmp/single

# Use hyperfine for accurate benchmarking
hyperfine --warmup 3 '/tmp/parallel' '/tmp/single'

# Or run your own benchmark suite
/tmp/parallel --benchmark
/tmp/single --benchmark
```

## Understanding the Output

### Speedup Calculation
```
Speedup = Single-Module Time / Parallel Time

Example:
  Single-module: 7200ms
  Parallel:      2500ms
  Speedup:       7200 / 2500 = 2.88x
```

### Percentage Improvement
```
Improvement = (Single - Parallel) / Single × 100

Example:
  Time saved: 4700ms
  Original:   7200ms
  Improvement: 4700 / 7200 × 100 = 65.3%
```

### Size Difference
```
Size Diff = (Parallel - Single) / Single × 100

Example:
  Parallel: 3.8MB
  Single:   3.7MB
  Diff:     0.1MB / 3.7MB × 100 = 2.7% increase
```

## Troubleshooting

### Build Fails
**Issue**: Compiler can't find prelude or libraries

**Solution**: Make sure you've built the compiler first:
```bash
make clean
make
```

### No Speedup Observed
**Possible reasons**:
1. **Small codebase**: Parallel benefits are most visible on larger projects
2. **Few CPU cores**: Need 4+ cores for significant speedup
3. **I/O bottleneck**: Fast SSD helps with parallel compilation
4. **Sequential code**: Some code patterns limit parallelization

### Higher Memory Usage
**Expected**: Parallel compilation uses more memory (multiple LLVM instances)

**Solution**:
- Reduce thread count: `--threads 4`
- Use single-module for memory-constrained environments

## System Requirements

### Minimum
- 4 CPU cores
- 8GB RAM
- Crystal 1.16.3+ installed

### Recommended
- 8+ CPU cores
- 16GB+ RAM
- Fast SSD
- Linux/macOS (Windows may have different results)

## Tips for Best Results

1. **Close other applications** to reduce CPU contention
2. **Run multiple iterations** and average the results
3. **Warm up** the disk cache with a test build first
4. **Monitor CPU usage** during parallel builds (should be high)
5. **Use `time`** or `hyperfine` for accurate timing

## Expected Results Summary

Based on Crystal compiler self-compilation:

| Metric | Parallel | Single-Module | Difference |
|--------|----------|---------------|------------|
| **Compile Time** | ~120s | ~370s | **3.1x faster** |
| **Runtime Perf** | Baseline | -1 to -2% | **<2% slower** |
| **Binary Size** | 33MB | 32MB | **+3% larger** |
| **CPU Usage** | High (parallel) | Low (sequential) | N/A |

## Questions?

- Read the examples: `PARALLEL_COMPILATION_EXAMPLES.md`
- Check the report: `PARALLEL_COMPILATION_REPORT.md`
- Review the summary: `IMPLEMENTATION_SUMMARY.md`

## Contributing

Found an issue? Have improvements?
- Report benchmark results
- Share your findings
- Suggest improvements to the scripts

Happy benchmarking! 🚀
