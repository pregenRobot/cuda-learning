#include <iostream>
#include <thrust/execution_policy.h>
#include <thrust/transform.h>
#include <vector>
#include <thrust/device_vector.h>

int main()
{
    auto invec = std::vector<float>{1.0, 2.0, 3.0};
    thrust::device_vector<float> d_invec = invec;
    thrust::device_vector<float> d_outvec(d_invec.size());

    thrust::transform(thrust::device, d_invec.begin(), d_invec.end(), d_outvec.begin(),
                  [] __device__ (float val) { return val * 2.0f; });
    auto outvec = d_outvec;

    for(auto f: outvec){
        std::cout << f << ",";
    }
    std::cout << std::endl;
}
