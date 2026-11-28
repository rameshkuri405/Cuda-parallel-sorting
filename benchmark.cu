
#include <iostream>
#include <vector>
#include <algorithm>
#include <random>
#include <fstream>
#include <chrono>
#include <cstdlib>

#include <cuda_runtime.h>
#include <thrust/device_vector.h>
#include <thrust/sort.h>

using namespace std;

#define CUDA_CHECK(call)                                      \
do {                                                          \
    cudaError_t error = call;                                 \
    if (error != cudaSuccess) {                               \
        cerr << "CUDA Error: " << cudaGetErrorString(error)   \
             << endl;                                         \
        exit(EXIT_FAILURE);                                   \
    }                                                         \
} while (0)


// GPU BITONIC SORT KERNEL
__global__ void bitonicSortKernel(int *data, int n, int j, int k)
{
    unsigned int i = threadIdx.x + blockIdx.x * blockDim.x;

    if (i < n)
    {
        unsigned int ixj = i ^ j;

        if (ixj > i && ixj < n)
        {
            if ((i & k) == 0)
            {
                if (data[i] > data[ixj])
                {
                    int temp = data[i];
                    data[i] = data[ixj];
                    data[ixj] = temp;
                }
            }
            else
            {
                if (data[i] < data[ixj])
                {
                    int temp = data[i];
                    data[i] = data[ixj];
                    data[ixj] = temp;
                }
            }
        }
    }
}


// GPU BITONIC SORT FUNCTION
float gpuBitonicSort(vector<int>& data)
{
    int n = static_cast<int>(data.size());

    int *d_data = nullptr;

    CUDA_CHECK(cudaMalloc(
        reinterpret_cast<void**>(&d_data),
        n * sizeof(int)));

    CUDA_CHECK(cudaMemcpy(
        d_data, data.data(),
        n * sizeof(int),
        cudaMemcpyHostToDevice));

    cudaEvent_t start, stop;

    CUDA_CHECK(cudaEventCreate(&start));
    CUDA_CHECK(cudaEventCreate(&stop));

    int threads = 256;
    int blocks = (n + threads - 1) / threads;

    CUDA_CHECK(cudaEventRecord(start));

    // Bitonic sorting stages
    for (int k = 2; k <= n; k *= 2)
    {
        for (int j = k / 2; j > 0; j /= 2)
        {
            bitonicSortKernel<<<blocks, threads>>>(
                d_data, n, j, k);

            CUDA_CHECK(cudaGetLastError());
        }
    }

    CUDA_CHECK(cudaEventRecord(stop));
    CUDA_CHECK(cudaEventSynchronize(stop));

    float milliseconds = 0;

    CUDA_CHECK(cudaEventElapsedTime(
        &milliseconds, start, stop));

    CUDA_CHECK(cudaMemcpy(
        data.data(), d_data,
        n * sizeof(int),
        cudaMemcpyDeviceToHost));

    CUDA_CHECK(cudaEventDestroy(start));
    CUDA_CHECK(cudaEventDestroy(stop));
    CUDA_CHECK(cudaFree(d_data));

    return milliseconds;
}


// THRUST SORT FUNCTION
float thrustSort(vector<int>& data)
{
    thrust::device_vector<int> d_data(
        data.begin(), data.end());

    cudaEvent_t start, stop;

    CUDA_CHECK(cudaEventCreate(&start));
    CUDA_CHECK(cudaEventCreate(&stop));

    CUDA_CHECK(cudaEventRecord(start));

    thrust::sort(d_data.begin(), d_data.end());

    CUDA_CHECK(cudaEventRecord(stop));
    CUDA_CHECK(cudaEventSynchronize(stop));

    float milliseconds = 0;

    CUDA_CHECK(cudaEventElapsedTime(
        &milliseconds, start, stop));

    thrust::copy(
        d_data.begin(), d_data.end(), data.begin());

    CUDA_CHECK(cudaEventDestroy(start));
    CUDA_CHECK(cudaEventDestroy(stop));

    return milliseconds;
}


// CPU SORT FUNCTION
double cpuSort(vector<int>& data)
{
    auto start = chrono::high_resolution_clock::now();

    sort(data.begin(), data.end());

    auto stop = chrono::high_resolution_clock::now();

    chrono::duration<double, milli> elapsed =
        stop - start;

    return elapsed.count();
}


// MAIN FUNCTION
int main()
{
    ofstream file("results.csv");

    if (!file.is_open())
    {
        cerr << "Cannot create results.csv" << endl;
        return 1;
    }

    file << "Array Size,Bitonic GPU (ms),"
         << "Thrust GPU (ms),CPU Sort (ms)\n";

    mt19937 rng(42);

    uniform_int_distribution<int> dist(0, 1000000);

    cout << "GPU PARALLEL SORTING EXPERIMENT\n";
    cout << "================================\n";

    for (int power = 16; power <= 24; power++)
    {
        int n = 1 << power;

        cout << "\nArray Size: " << n << endl;

        vector<int> original(n);

        for (int i = 0; i < n; i++)
        {
            original[i] = dist(rng);
        }

        // Create independent copies
        vector<int> bitonicData = original;
        vector<int> thrustData = original;
        vector<int> cpuData = original;

        // CPU sorting
        double cpuTime = cpuSort(cpuData);

        // GPU Bitonic sorting
        float bitonicTime =
            gpuBitonicSort(bitonicData);

        // GPU Thrust sorting
        float thrustTime =
            thrustSort(thrustData);

        // Verify correctness
        bool bitonicCorrect =
            (bitonicData == cpuData);

        bool thrustCorrect =
            (thrustData == cpuData);

        cout << "Bitonic GPU: "
             << bitonicTime << " ms\n";

        cout << "Thrust GPU: "
             << thrustTime << " ms\n";

        cout << "CPU Sort: "
             << cpuTime << " ms\n";

        cout << "Bitonic Correct: "
             << (bitonicCorrect ? "YES" : "NO") << endl;

        cout << "Thrust Correct: "
             << (thrustCorrect ? "YES" : "NO") << endl;

        if (!bitonicCorrect || !thrustCorrect)
        {
            cerr << "Sorting verification failed!" << endl;
            file.close();
            return 1;
        }

        // Save results
        file << n << ","
             << bitonicTime << ","
             << thrustTime << ","
             << cpuTime << "\n";

        file.flush();
    }

    file.close();

    cout << "\n================================\n";
    cout << "BENCHMARK COMPLETED SUCCESSFULLY\n";
    cout << "Results saved in results.csv\n";

    return 0;
}
