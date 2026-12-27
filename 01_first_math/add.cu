// Simple vector add with Thrust: C = A + B.
//
// Uses thrust::device_vector when a CUDA device is present, and falls back
// to thrust::host_vector when there is none (e.g. a machine without a GPU),
// so the same binary verifies correctly in both cases.

#include <cmath>
#include <cstdio>

#include <cuda_runtime.h>
#include <thrust/device_vector.h>
#include <thrust/functional.h>
#include <thrust/host_vector.h>
#include <thrust/system_error.h>
#include <thrust/transform.h>

int main() {
    const int N = 1 << 20;  // ~1M elements

    // Fill inputs on the host: A[i] = i, B[i] = 2i, so C[i] should be 3i.
    thrust::host_vector<float> h_a(N), h_b(N), h_c(N);
    for (int i = 0; i < N; ++i) {
        h_a[i] = static_cast<float>(i);
        h_b[i] = static_cast<float>(2 * i);
    }

    int device_count = 0;
    cudaError_t err = cudaGetDeviceCount(&device_count);
    if (err != cudaSuccess) {
        // No usable driver/device: clear the error and use the host path.
        (void)cudaGetLastError();
        device_count = 0;
    }

    bool used_gpu = false;
    if (device_count > 0) {
        try {
            thrust::device_vector<float> d_a = h_a;
            thrust::device_vector<float> d_b = h_b;
            thrust::device_vector<float> d_c(N);
            thrust::transform(d_a.begin(), d_a.end(), d_b.begin(), d_c.begin(),
                              thrust::plus<float>());
            h_c = d_c;
            used_gpu = true;
            std::printf("Using CUDA device 0 (%d device(s) found)\n", device_count);
        } catch (const thrust::system_error& e) {
            std::printf("Device path failed (%s), falling back to host\n", e.what());
        }
    }
    if (!used_gpu) {
        thrust::transform(h_a.begin(), h_a.end(), h_b.begin(), h_c.begin(),
                          thrust::plus<float>());
        std::printf("No CUDA device available, using host vectors\n");
    }

    // Verify every element.
    int errors = 0;
    for (int i = 0; i < N; ++i) {
        float expected = 3.0f * static_cast<float>(i);
        if (std::fabs(h_c[i] - expected) > 1e-3f) {
            if (errors < 5) {
                std::printf("Mismatch at %d: got %f, expected %f\n", i, h_c[i], expected);
            }
            ++errors;
        }
    }

    std::printf("First elements: %g %g %g %g\n", h_c[0], h_c[1], h_c[2], h_c[3]);
    if (errors == 0) {
        std::printf("PASS: all %d elements correct (%s path)\n", N,
                    used_gpu ? "GPU" : "host");
        return 0;
    }
    std::printf("FAIL: %d mismatches\n", errors);
    return 1;
}
