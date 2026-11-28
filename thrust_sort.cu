
#include <iostream>
#include <thrust/host_vector.h>
#include <thrust/device_vector.h>
#include <thrust/sort.h>

int main()
{
    thrust::host_vector<int> h_data =
        {12, 4, 7, 3, 15, 8, 1, 10,
         6, 2, 14, 5, 9, 11, 0, 13};

    thrust::device_vector<int> d_data = h_data;

    thrust::sort(d_data.begin(), d_data.end());

    h_data = d_data;

    std::cout << "Thrust Sorted Array:\n";

    for (int i = 0; i < h_data.size(); i++)
        std::cout << h_data[i] << " ";

    std::cout << std::endl;

    return 0;
}
