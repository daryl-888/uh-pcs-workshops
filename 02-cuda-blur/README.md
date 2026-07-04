# Workshop 2: CUDA Image Blur

Write your first GPU kernel: a box blur over a grayscale image. You'll fill in the `TODO`s in `blur.cu` — the scaffolding (image I/O, timing, CPU reference) is done for you.

## Learning Objectives

- Understand the CUDA execution model: threads → blocks → grid
- Compute a global thread index from `blockIdx`, `blockDim`, `threadIdx`
- Move data between host and device (`cudaMalloc`, `cudaMemcpy`, `cudaFree`)
- Launch a kernel with a 2D grid and handle image-boundary conditions
- Compare GPU vs CPU timing and reason about when the GPU wins

## Requirements

- **CUDA Toolkit 12.x** (12.0+; `nvcc --version` to check)
- Any NVIDIA GPU with compute capability 5.0+ (roughly GTX 900-series or newer)
- Input images: PGM format (a converter note is in `blur.cu`'s header comment; `magick photo.jpg photo.pgm` works too)

## Build & Run

### On your own machine

```bash
nvcc -O2 -o blur blur.cu
./blur input.pgm output.pgm
```

### On Carya (UH cluster)

```bash
module load CUDA            # loads the default CUDA toolkit
nvcc -O2 -o blur blur.cu
# GPU nodes require a job — don't run on the login node:
srun --gres=gpu:1 -t 00:05:00 ./blur input.pgm output.pgm
```

(Partition names change; `sinfo` lists current GPU partitions. See the [HPE DSI docs](https://hpedsi.uh.edu/) for current Carya usage.)

## Your Task

Open `blur.cu` and complete the four `TODO`s in order. Each builds on the last:

1. Global thread index (x, y) for a 2D launch
2. Bounds check (images are rarely a multiple of your block size)
3. The blur loop itself — average a `(2*RADIUS+1)²` window, clamping at edges
4. Host-side: allocate, copy in, launch, copy out, free

The program verifies your GPU output against the CPU reference and prints both timings — you'll know immediately if it's right.

**Solution in [`solution/`](solution/) — struggle first, it's the whole point.**
