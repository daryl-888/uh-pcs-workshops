// Workshop 2: CUDA Image Blur — SOLUTION
// Build: nvcc -O2 -o blur blur.cu
// Usage: ./blur input.pgm output.pgm

#include <cstdio>
#include <cstdlib>
#include <cstring>
#include <ctime>
#include <cuda_runtime.h>

#define RADIUS 4

#define CUDA_CHECK(call)                                                  \
    do {                                                                  \
        cudaError_t err__ = (call);                                       \
        if (err__ != cudaSuccess) {                                       \
            fprintf(stderr, "CUDA error %s at %s:%d\n",                   \
                    cudaGetErrorString(err__), __FILE__, __LINE__);       \
            exit(1);                                                      \
        }                                                                 \
    } while (0)

// ---------------------------------------------------------------------------
__global__ void blurKernel(const unsigned char *in, unsigned char *out,
                           int width, int height) {
    // TODO 1: global pixel coordinates
    int x = blockIdx.x * blockDim.x + threadIdx.x;
    int y = blockIdx.y * blockDim.y + threadIdx.y;

    // TODO 2: threads outside the image do nothing
    if (x >= width || y >= height) return;

    // TODO 3: clamped window average
    int sum = 0, count = 0;
    for (int dy = -RADIUS; dy <= RADIUS; ++dy)
        for (int dx = -RADIUS; dx <= RADIUS; ++dx) {
            int nx = x + dx, ny = y + dy;
            if (nx >= 0 && nx < width && ny >= 0 && ny < height) {
                sum += in[ny * width + nx];
                ++count;
            }
        }
    out[y * width + x] = (unsigned char)(sum / count);
}

// ---------------------------------------------------------------------------
static void blurCPU(const unsigned char *in, unsigned char *out,
                    int width, int height) {
    for (int y = 0; y < height; ++y)
        for (int x = 0; x < width; ++x) {
            int sum = 0, count = 0;
            for (int dy = -RADIUS; dy <= RADIUS; ++dy)
                for (int dx = -RADIUS; dx <= RADIUS; ++dx) {
                    int nx = x + dx, ny = y + dy;
                    if (nx >= 0 && nx < width && ny >= 0 && ny < height) {
                        sum += in[ny * width + nx];
                        ++count;
                    }
                }
            out[y * width + x] = (unsigned char)(sum / count);
        }
}

// --------------------------- PGM I/O ---------------------------------------
static unsigned char *readPGM(const char *path, int *w, int *h) {
    FILE *f = fopen(path, "rb");
    if (!f) { perror(path); exit(1); }
    int maxval;
    if (fscanf(f, "P5 %d %d %d", w, h, &maxval) != 3 || maxval != 255) {
        fprintf(stderr, "%s: need binary 8-bit PGM (P5, maxval 255)\n", path);
        exit(1);
    }
    fgetc(f);
    unsigned char *data = (unsigned char *)malloc((size_t)*w * *h);
    if (fread(data, 1, (size_t)*w * *h, f) != (size_t)*w * *h) {
        fprintf(stderr, "%s: truncated\n", path); exit(1);
    }
    fclose(f);
    return data;
}

static void writePGM(const char *path, const unsigned char *data, int w, int h) {
    FILE *f = fopen(path, "wb");
    if (!f) { perror(path); exit(1); }
    fprintf(f, "P5\n%d %d\n255\n", w, h);
    fwrite(data, 1, (size_t)w * h, f);
    fclose(f);
}

static double nowMs(void) {
    struct timespec ts;
    clock_gettime(CLOCK_MONOTONIC, &ts);
    return ts.tv_sec * 1e3 + ts.tv_nsec / 1e6;
}

// ---------------------------------------------------------------------------
int main(int argc, char **argv) {
    if (argc != 3) {
        fprintf(stderr, "usage: %s input.pgm output.pgm\n", argv[0]);
        return 1;
    }
    int width, height;
    unsigned char *hIn = readPGM(argv[1], &width, &height);
    size_t bytes = (size_t)width * height;
    unsigned char *hOut = (unsigned char *)malloc(bytes);
    unsigned char *hRef = (unsigned char *)malloc(bytes);

    double t0 = nowMs();
    blurCPU(hIn, hRef, width, height);
    double cpuMs = nowMs() - t0;

    // TODO 4: host side
    unsigned char *dIn, *dOut;
    t0 = nowMs();
    CUDA_CHECK(cudaMalloc(&dIn, bytes));                              // (a)
    CUDA_CHECK(cudaMalloc(&dOut, bytes));
    CUDA_CHECK(cudaMemcpy(dIn, hIn, bytes, cudaMemcpyHostToDevice));  // (b)

    dim3 block(16, 16);                                               // (c)
    dim3 grid((width + block.x - 1) / block.x,
              (height + block.y - 1) / block.y);
    blurKernel<<<grid, block>>>(dIn, dOut, width, height);
    CUDA_CHECK(cudaGetLastError());

    CUDA_CHECK(cudaMemcpy(hOut, dOut, bytes, cudaMemcpyDeviceToHost)); // (d)
    CUDA_CHECK(cudaFree(dIn));                                         // (e)
    CUDA_CHECK(cudaFree(dOut));
    CUDA_CHECK(cudaDeviceSynchronize());
    double gpuMs = nowMs() - t0;

    size_t bad = 0;
    for (size_t i = 0; i < bytes; ++i)
        if (abs((int)hOut[i] - (int)hRef[i]) > 1) ++bad;

    printf("CPU: %8.2f ms\nGPU: %8.2f ms  (%.1fx)\n", cpuMs, gpuMs,
           gpuMs > 0 ? cpuMs / gpuMs : 0.0);
    printf(bad == 0 ? "PASS — output matches CPU reference\n"
                    : "FAIL — %zu mismatched pixels\n", bad);

    writePGM(argv[2], hOut, width, height);
    free(hIn); free(hOut); free(hRef);
    return bad != 0;
}
