
#include <stdio.h>
#include <stdlib.h>
#include <cuda_runtime.h>
#include <algorithm>

#define N 16

__global__ void bitonicSort(int *data, int j, int k)
{
    unsigned int i = threadIdx.x;

    unsigned int ixj = i ^ j;

    if (ixj > i)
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

int main()
{
    int h_data[N] = {12, 4, 7, 3, 15, 8, 1, 10,
                     6, 2, 14, 5, 9, 11, 0, 13};

    int *d_data;

    cudaMalloc(&d_data, N * sizeof(int));

    cudaMemcpy(d_data, h_data, N * sizeof(int),
               cudaMemcpyHostToDevice);

    for (int k = 2; k <= N; k *= 2)
    {
        for (int j = k / 2; j > 0; j /= 2)
        {
            bitonicSort<<<1, N>>>(d_data, j, k);
            cudaDeviceSynchronize();
        }
    }

    cudaMemcpy(h_data, d_data, N * sizeof(int),
               cudaMemcpyDeviceToHost);

    printf("Sorted array:\n");

    for (int i = 0; i < N; i++)
        printf("%d ", h_data[i]);

    printf("\n");

    cudaFree(d_data);

    return 0;
}
