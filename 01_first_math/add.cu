#include <cstdio>
#include <iostream>
#include <vector>
#include <cuda_runtime.h>

void print_results(const float* values, int count);


__global__ void vector_add(float* vec_a, float* vec_b, float* vec_c, int bounds){
    int idx = blockIdx.x * blockDim.x + threadIdx.x;
    if(idx < bounds){
        vec_c[idx] = vec_a[idx] + vec_b[idx];
    }
}

int main()
{
    // constants
    constexpr size_t size = 1'0;
    int thread_count = 256;
    int block_count = size / thread_count + 1;


    float* h_vec_a = static_cast<float*>(malloc(sizeof(float) * size));
    float* h_vec_b = static_cast<float*>(malloc(sizeof(float) * size));
    float* h_vec_c = static_cast<float*>(malloc(sizeof(float) * size));

    for(int i = 0; i < size; i++){
        h_vec_a[i] = i % 2;
    }
    for(int i = 0; i < size; i++){
        h_vec_b[i] = i % 2 + 1;
    }

    // gpu
    float* d_vec_a;
    float* d_vec_b;
    float* d_vec_c;

    cudaMalloc(&d_vec_a, sizeof(float)*size);
    cudaMalloc(&d_vec_b, sizeof(float)*size);
    cudaMalloc(&d_vec_c, sizeof(float)*size);

    cudaMemcpy(d_vec_a, h_vec_a, sizeof(float)*size,cudaMemcpyHostToDevice);
    cudaMemcpy(d_vec_b, h_vec_b, sizeof(float)*size,cudaMemcpyHostToDevice);

    vector_add<<<block_count,thread_count>>>(d_vec_a, d_vec_b, d_vec_c, size);

    cudaMemcpy(h_vec_c, d_vec_c, sizeof(float)*size,cudaMemcpyDeviceToHost);

    cudaFree(d_vec_a);
    cudaFree(d_vec_b);
    cudaFree(d_vec_c);

    print_results(h_vec_c, size);

    free(h_vec_a);
    free(h_vec_b);
    free(h_vec_c);

    // cudaMalloc(d_vec_a, sizeof(h_vec_a));
}
