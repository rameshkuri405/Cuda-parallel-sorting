# Parallel Sorting on the GPU

**CUDA Lab Evaluation 2 | Theme 8**

## Objective
To sort large integer arrays on the GPU using a custom bitonic sort kernel, and to compare its performance with the Thrust library sort (`thrust::sort`) and the CPU reference (`std::sort`) for array sizes from 2^16 to 2^24.

## View the presentation
The slides can be viewed directly in the browser: **[CUDA_Lab_Eval2_Theme8_Parallel_Sorting_v3.pdf](CUDA_Lab_Eval2_Theme8_Parallel_Sorting_v3.pptx)**
(The editable PowerPoint is also in this repo: `CUDA_Lab_Eval2_Theme8_Parallel_Sorting_v2.pptx`.)


## Environment
| Component | Details |
|---|---|
| GPU | NVIDIA GeForce RTX 5060 Ti (16 GB) |
| CUDA Toolkit | 13.4 |
| Host compiler | MSVC 19.44 (Visual Studio 2022 Build Tools) |
| Operating system | Windows (x64 Native Tools Command Prompt) |

## Methodology
**Bitonic sort (custom kernel)**
- One thread per element, 256 threads per block.
- Thread `i` pairs with partner `i ^ j`; the direction of each compare-exchange is selected by bit `k` of `i`.
- One kernel launch per (k, j) step: 136 launches for 2^16 elements and 300 launches for 2^24 elements.
- Data is held in global memory, and the array size must be a power of two.

**Thrust**
- `thrust::sort` applied to a `device_vector`.

**CPU reference**
- `std::sort` applied to a host vector.

**Test data and measurement**
- Random integers in the range 0 to 1,000,000 (fixed seed 42); each method sorts an identical copy of the data.
- GPU timing: CUDA events around the bitonic kernels and around `thrust::sort` (kernel time only; PCIe transfers are excluded).
- CPU timing: `std::chrono` around `std::sort`.

**Correctness**
- The bitonic and Thrust outputs are compared against the `std::sort` result for every array size. All sizes passed.

## Results
| Array size | CPU `std::sort` (ms) | Bitonic GPU (ms) | Thrust GPU (ms) | Bitonic speedup | Thrust speedup | Sorted correctly |
|---:|---:|---:|---:|---:|---:|:---:|
| 65,536 | 7.8118 | 192.846 | 3.95088 | 0.04x | 2.0x | Yes |
| 131,072 | 16.9723 | 1.84387 | 0.12128 | 9.20x | 139.9x | Yes |
| 262,144 | 35.8239 | 2.17002 | 0.673856 | 16.51x | 53.2x | Yes |
| 524,288 | 75.6303 | 1.72733 | 0.625248 | 43.78x | 121.0x | Yes |
| 1,048,576 | 157.743 | 2.06528 | 0.608416 | 76.38x | 259.3x | Yes |
| 2,097,152 | 331.066 | 3.56566 | 0.697952 | 92.85x | 474.3x | Yes |
| 4,194,304 | 677.299 | 6.66634 | 1.10909 | 101.60x | 610.7x | Yes |
| 8,388,608 | 1370.9 | 14.8676 | 2.02669 | 92.21x | 676.4x | Yes |
| 16,777,216 | 2685.34 | 84.3583 | 3.69709 | 31.83x | 726.3x | Yes |

Speedup = CPU time / GPU time.

![Sorting performance](sorting_performance.svg)

## Analysis
- **Library sort is fastest.** Thrust outperforms both the custom kernel and the CPU at every size from 131,072 elements upward, reaching about 726x speedup over the CPU at 16.7 million elements (3.70 ms versus 2685.34 ms).
- **Bitonic sort scales well but trails Thrust.** The custom kernel is faster than the CPU from 131,072 elements onward. It is slower than Thrust because it needs many kernel launches, each of which re-reads the full array from global memory, whereas Thrust uses a tuned radix sort with far fewer passes.
- **Performance drop at 16.7 million elements.** The bitonic time rises from 14.87 ms (8.4M) to 84.36 ms (16.7M), much more than the doubling of data would suggest. This is likely because the 64 MB array no longer fits in the GPU's L2 cache (an estimate, not a measured result).

## Limitations
- Each array size was timed once, without a warm-up run, so the first row (65,536 elements) includes one-time start-up overhead.
- PCIe transfer time is not included in the GPU timings.

