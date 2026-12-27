#include <cstdio>
#include <thrust/execution_policy.h>
#include <thrust/transform.h>
#include <vector>

int main()
{
    auto invec = std::vector{1.0, 2.0, 3.0};
    auto outvec = std::vector<double>(invec.size());
    thrust::transform(thrust::host, invec.begin(), invec.end(), outvec.begin(),
                      [](double val) { return val * 2; });
    for (double v : outvec) {
        std::printf("%g ", v);
    }
    std::printf("\n");
    return 0;
}
