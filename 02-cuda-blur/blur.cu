// Workshop 2: CUDA Image Blur — STARTER CODE
// Complete TODO 1–4. Build: nvcc -O2 -o blur blur.cu
// Usage: ./blur input.pgm output.pgm
// (PGM = dead-simple grayscale format. Convert anything with:
//   magick photo.jpg -colorspace Gray -depth 8 photo.pgm )

#include <cstdio>
#include <cstdlib>
#include <cstring>
#include <ctime>
#include <cuda_runtime.h>

#define RADIUS 4  // blur window is (2*RADIUS+1) x (2*RADIUS+1)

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
// GPU kernel — YOUR WORK STARTS HERE
// ---------------------------------------------------------------------------
__global__ void blurKernel(const unsigned char *in, unsigned char *out,
                           int width, int height) {
    // TODO 1: compute this thread's pixel coordinates (x, y).
    // Hint: each block covers a BLOCK_DIM x BLOCK_DIM tile of the image.
    //       Combine blockIdx, blockDim, and threadIdx.
    int x = 0;  // FIXME
    int y = 0;  // FIXME

    // TODO 2: bounds check. The grid is rounded UP to cover the whole image,
    // so some threads land outside it. What should those threads do?

    // TODO 3: average all pixels in the (2*RADIUS+1)^2 window centered at
    // (x, y). Clamp the window at image edges: only sum pixels that exist,
    // and divide by the number you actually summed (not a fixed 81!).
    // Write the result to out[y * width + x].
    int sum = 0, count = 0;
    // ... your nested loop here ...
    (void)sum; (void)count; (void)in; (void)out; (void)width; (void)height;
}

// ---------------------------------------------------------------------------
// CPU reference (already done — this is what "correct" means)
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

// --------------------------- PGM I/O (done) --------------------------------
static unsigned char *readPGM(const char *path, int *w, int *h) {
    FILE *f = fopen(path, "rb");
    if (!f) { perror(path); exit(1); }
    int maxval;
    if (fscanf(f, "P5 %d %d %d", w, h, &maxval) != 3 || maxval != 255) {
        fprintf(stderr, "%s: need binary 8-bit PGM (P5, maxval 255)\n", path);
        exit(1);
    }
    fgetc(f);  // single whitespace after header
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

    // CPU reference + timing
    double t0 = nowMs();
    blurCPU(hIn, hRef, width, height);
    double cpuMs = nowMs() - t0;

    // TODO 4: the host side.
    //   a) cudaMalloc device buffers dIn, dOut (bytes each)
    //   b) cudaMemcpy hIn -> dIn
    //   c) launch blurKernel with a 2D grid of 16x16 blocks that covers the
    //      whole image (round up! (width + 15) / 16 blocks in x, etc.)
    //   d) cudaMemcpy dOut -> hOut
    //   e) cudaFree both buffers
    // Wrap every CUDA call in CUDA_CHECK(...).
    double gpuMs = 0.0;
    t0 = nowMs();
    // ... your code here ...
    CUDA_CHECK(cudaDeviceSynchronize());
    gpuMs = nowMs() - t0;

    // Verify against CPU reference
    size_t bad = 0;
    for (size_t i = 0; i < bytes; ++i)
        if (abs((int)hOut[i] - (int)hRef[i]) > 1) ++bad;  // ±1 rounding slack

    printf("CPU: %8.2f ms\nGPU: %8.2f ms  (%.1fx)\n", cpuMs, gpuMs,
           gpuMs > 0 ? cpuMs / gpuMs : 0.0);
    printf(bad == 0 ? "PASS — output matches CPU reference\n"
                    : "FAIL — %zu mismatched pixels\n", bad);

    writePGM(argv[2], hOut, width, height);
    free(hIn); free(hOut); free(hRef);
    return bad != 0;
}
