#include <print>

void print_results(const float* values, int count)
{
    for (int i = 0; i < count; i++) {
        std::println("{}", values[i]);
    }
}
