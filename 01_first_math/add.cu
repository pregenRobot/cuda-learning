#include <chrono>
#include <cuda_runtime.h>
#include <iostream>
#include <omp.h>
#include <vector>
#include <print>

__host__ __device__ inline float compute_op(float x, float y)
{
    return x + y;
}

__global__ void add_kernel(const float *a, const float *b, float *c, size_t n)
{
    size_t idx = (size_t)blockIdx.x * blockDim.x + threadIdx.x;
    if (idx < n)
    {
        c[idx] = compute_op(a[idx], b[idx]);
    }
}

void print_head(const std::vector<float> &v, size_t count = 5)
{
    std::cout << '[';
    size_t limit = std::min(count, v.size());
    for (size_t i = 0; i < limit; i++)
    {
        std::cout << v[i] << (i + 1 < limit ? ", " : "");
    }
    std::cout << " ...]\n";
}

void add_cpu(const float *a, const float *b, float *c, size_t n)
{
#pragma omp parallel for schedule(static)
    for (size_t i = 0; i < n; i++)
    {
        c[i] = compute_op(a[i], b[i]);
    }
}

int main()
{
    const size_t N = 10;  // 250 million floats (~3 GB total)
    const int ITERS = 20; // 5 billion additions total
    const size_t bytes = N * sizeof(float);

    std::vector<float> h_a(N, 1.5f);
    std::vector<float> h_b(N, 2.5f);
    std::vector<float> h_c(N, 0.0f);

#ifdef USE_GPU
    float *d_a, *d_b, *d_c;
    cudaMalloc(&d_a, bytes);
    cudaMalloc(&d_b, bytes);
    cudaMalloc(&d_c, bytes);
    cudaMemcpy(d_a, h_a.data(), bytes, cudaMemcpyHostToDevice);
    cudaMemcpy(d_b, h_b.data(), bytes, cudaMemcpyHostToDevice);

    int threads = 256;
    int blocks = (N + threads - 1) / threads;
    add_kernel<<<blocks, threads>>>(d_a, d_b, d_c, N);
    cudaDeviceSynchronize();

    auto start = std::chrono::high_resolution_clock::now();
    for (int iter = 0; iter < ITERS; iter++)
    {
        add_kernel<<<blocks, threads>>>(d_a, d_b, d_c, N);
    }
    cudaDeviceSynchronize();
    auto end = std::chrono::high_resolution_clock::now();

    cudaMemcpy(h_c.data(), d_c, bytes, cudaMemcpyDeviceToHost);
    print_head(h_c);
    cudaFree(d_a);
    cudaFree(d_b);
    cudaFree(d_c);
    cudaDeviceReset();
    std::cout << "[GPU RTX 4070] ";
#else
    add_cpu(h_a.data(), h_b.data(), h_c.data(), N);

    auto start = std::chrono::high_resolution_clock::now();
    for (int iter = 0; iter < ITERS; iter++)
    {
        add_cpu(h_a.data(), h_b.data(), h_c.data(), N);
    }
    auto end = std::chrono::high_resolution_clock::now();
    std::cout << "[CPU Ryzen 5700X (" << omp_get_max_threads() << " threads)] ";
#endif

    double ms = std::chrono::duration<double, std::milli>(end - start).count();
    std::cout << "h_c[0] = " << h_c[0] << " | " << ITERS << " iters: " << ms << " ms (" << (ms / ITERS) << " ms/iter)\n";
    return 0;
}
