// Workshop 3: Parallel Ray Tracer — SOLUTION
// Build: nvcc -O2 -o raytracer raytracer.cu
// Usage: ./raytracer out.ppm

#include <cstdio>
#include <cstdlib>
#include <cmath>
#include <ctime>
#include <cuda_runtime.h>

#define WIDTH  1280
#define HEIGHT 720

#define CUDA_CHECK(call)                                                  \
    do {                                                                  \
        cudaError_t err__ = (call);                                       \
        if (err__ != cudaSuccess) {                                       \
            fprintf(stderr, "CUDA error %s at %s:%d\n",                   \
                    cudaGetErrorString(err__), __FILE__, __LINE__);       \
            exit(1);                                                      \
        }                                                                 \
    } while (0)

// TODO 1: __host__ __device__ lets one function compile for both targets.
#define HD __host__ __device__

// ------------------------------- math --------------------------------------
struct Vec3 { float x, y, z; };

HD static inline Vec3 v3(float x, float y, float z) { Vec3 v = {x, y, z}; return v; }
HD static inline Vec3 add(Vec3 a, Vec3 b) { return v3(a.x + b.x, a.y + b.y, a.z + b.z); }
HD static inline Vec3 sub(Vec3 a, Vec3 b) { return v3(a.x - b.x, a.y - b.y, a.z - b.z); }
HD static inline Vec3 scale(Vec3 a, float s) { return v3(a.x * s, a.y * s, a.z * s); }
HD static inline float dot(Vec3 a, Vec3 b) { return a.x * b.x + a.y * b.y + a.z * b.z; }
HD static inline Vec3 norm(Vec3 a) { return scale(a, 1.0f / sqrtf(dot(a, a))); }

// ------------------------------- scene -------------------------------------
struct Sphere { Vec3 center; float radius; Vec3 color; };

#define NSPHERES 3
HD static inline Sphere getSphere(int i) {
    // (function instead of a global array so it works on the device too)
    if (i == 0) { Sphere s = {{ 0.0f, 0.0f, -3.0f}, 1.0f,  {0.9f, 0.2f, 0.2f}}; return s; }
    if (i == 1) { Sphere s = {{ 1.6f, -0.4f, -2.2f}, 0.6f, {0.2f, 0.9f, 0.3f}}; return s; }
    Sphere s = {{-1.6f, -0.3f, -2.5f}, 0.7f, {0.25f, 0.4f, 0.95f}}; return s;
}

// Ray-sphere intersection: returns hit distance or -1
HD static inline float hitSphere(Vec3 orig, Vec3 dir, Sphere s) {
    Vec3 oc = sub(orig, s.center);
    float b = dot(oc, dir);
    float c = dot(oc, oc) - s.radius * s.radius;
    float disc = b * b - c;
    if (disc < 0.0f) return -1.0f;
    float t = -b - sqrtf(disc);
    return t > 1e-3f ? t : -1.0f;
}

// Trace one pixel: sphere hit -> diffuse shade; floor -> checkerboard; else sky
HD static inline Vec3 tracePixel(int px, int py) {
    float aspect = (float)WIDTH / HEIGHT;
    float u = (2.0f * (px + 0.5f) / WIDTH - 1.0f) * aspect;
    float v = 1.0f - 2.0f * (py + 0.5f) / HEIGHT;
    Vec3 orig = v3(0.0f, 0.3f, 1.0f);
    Vec3 dir = norm(v3(u, v, -1.5f));
    Vec3 lightDir = norm(v3(-0.5f, 1.0f, 0.5f));

    float tMin = 1e30f; int hit = -1;
    for (int i = 0; i < NSPHERES; ++i) {
        float t = hitSphere(orig, dir, getSphere(i));
        if (t > 0.0f && t < tMin) { tMin = t; hit = i; }
    }
    if (hit >= 0) {
        Sphere s = getSphere(hit);
        Vec3 p = add(orig, scale(dir, tMin));
        Vec3 n = norm(sub(p, s.center));
        float diff = fmaxf(dot(n, lightDir), 0.0f);
        return scale(s.color, 0.15f + 0.85f * diff);
    }
    if (dir.y < 0.0f) {  // floor plane y = -1
        float t = (-1.0f - orig.y) / dir.y;
        Vec3 p = add(orig, scale(dir, t));
        if (t > 0.0f && fabsf(p.x) < 6.0f && p.z > -12.0f) {
            int check = ((int)floorf(p.x) + (int)floorf(p.z)) & 1;
            float shade = check ? 0.85f : 0.25f;
            return v3(shade, shade, shade);
        }
    }
    float t = 0.5f * (dir.y + 1.0f);  // sky gradient
    return add(scale(v3(1.0f, 1.0f, 1.0f), 1.0f - t), scale(v3(0.5f, 0.7f, 1.0f), t));
}

// --------------------------- GPU kernel ------------------------------------
__global__ void renderKernel(Vec3 *fb) {
    // TODO 2: identical index math to the blur kernel
    int px = blockIdx.x * blockDim.x + threadIdx.x;
    int py = blockIdx.y * blockDim.y + threadIdx.y;
    if (px >= WIDTH || py >= HEIGHT) return;
    fb[py * WIDTH + px] = tracePixel(px, py);
}

// --------------------------- CPU reference ---------------------------------
static void renderCPU(Vec3 *fb) {
    for (int py = 0; py < HEIGHT; ++py)
        for (int px = 0; px < WIDTH; ++px)
            fb[py * WIDTH + px] = tracePixel(px, py);
}

// ------------------------------ output -------------------------------------
static void writePPM(const char *path, const Vec3 *fb) {
    FILE *f = fopen(path, "wb");
    if (!f) { perror(path); exit(1); }
    fprintf(f, "P6\n%d %d\n255\n", WIDTH, HEIGHT);
    for (int i = 0; i < WIDTH * HEIGHT; ++i) {
        unsigned char rgb[3] = {
            (unsigned char)(fminf(fb[i].x, 1.0f) * 255.0f),
            (unsigned char)(fminf(fb[i].y, 1.0f) * 255.0f),
            (unsigned char)(fminf(fb[i].z, 1.0f) * 255.0f)
        };
        fwrite(rgb, 1, 3, f);
    }
    fclose(f);
}

static double nowMs(void) {
    struct timespec ts;
    clock_gettime(CLOCK_MONOTONIC, &ts);
    return ts.tv_sec * 1e3 + ts.tv_nsec / 1e6;
}

// ---------------------------------------------------------------------------
int main(int argc, char **argv) {
    const char *outPath = argc > 1 ? argv[1] : "out.ppm";
    size_t npix = (size_t)WIDTH * HEIGHT;
    Vec3 *hRef = (Vec3 *)malloc(npix * sizeof(Vec3));
    Vec3 *hGpu = (Vec3 *)malloc(npix * sizeof(Vec3));

    double t0 = nowMs();
    renderCPU(hRef);
    double cpuMs = nowMs() - t0;

    // TODO 3: allocate, launch, copy back, free
    Vec3 *dFb;
    t0 = nowMs();
    CUDA_CHECK(cudaMalloc(&dFb, npix * sizeof(Vec3)));
    dim3 block(16, 16);
    dim3 grid((WIDTH + block.x - 1) / block.x,
              (HEIGHT + block.y - 1) / block.y);
    renderKernel<<<grid, block>>>(dFb);
    CUDA_CHECK(cudaGetLastError());
    CUDA_CHECK(cudaMemcpy(hGpu, dFb, npix * sizeof(Vec3), cudaMemcpyDeviceToHost));
    CUDA_CHECK(cudaFree(dFb));
    CUDA_CHECK(cudaDeviceSynchronize());
    double gpuMs = nowMs() - t0;

    size_t bad = 0;
    for (size_t i = 0; i < npix; ++i)
        if (fabsf(hGpu[i].x - hRef[i].x) > 1e-3f ||
            fabsf(hGpu[i].y - hRef[i].y) > 1e-3f ||
            fabsf(hGpu[i].z - hRef[i].z) > 1e-3f) ++bad;

    printf("CPU render: %8.2f ms\nGPU render: %8.2f ms  (%.1fx)\n",
           cpuMs, gpuMs, gpuMs > 0 ? cpuMs / gpuMs : 0.0);
    printf(bad == 0 ? "PASS — GPU image matches CPU reference\n"
                    : "FAIL — %zu mismatched pixels\n", bad);

    writePPM(outPath, bad == 0 ? hGpu : hRef);
    printf("wrote %s\n", outPath);
    free(hRef); free(hGpu);
    return bad != 0;
}
