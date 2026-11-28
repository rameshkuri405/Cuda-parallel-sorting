
#include <iostream>
#include <algorithm>

using namespace std;

int main()
{
    int data[16] = {
        12, 4, 7, 3, 15, 8, 1, 10,
        6, 2, 14, 5, 9, 11, 0, 13
    };

    sort(data, data + 16);

    cout << "CPU Sorted Array:\n";

    for (int i = 0; i < 16; i++)
    {
        cout << data[i] << " ";
    }

    cout << endl;

    return 0;
}
