# Workshop 3: Parallel Ray Tracer

The capstone: render a sphere scene by shooting one ray per pixel — the classic "embarrassingly parallel" problem. You port a working CPU ray tracer to CUDA and watch a minutes-long render finish in milliseconds.

## Learning Objectives

- Recognize embarrassingly parallel structure (every pixel is independent)
- Port CPU code to a CUDA kernel: what changes, what doesn't (`__device__` functions)
- Reuse the Workshop 2 recipe: 2D grid, index math, bounds check, memcpy dance
- Measure and explain the speedup; discuss where it comes from (and its limits — Amdahl's law)

## Requirements

Same as Workshop 2: **CUDA Toolkit 12.x**, NVIDIA GPU (CC 5.0+), or a Carya GPU node.

## Build & Run

```bash
# Personal machine:
nvcc -O2 -o raytracer raytracer.cu
./raytracer out.ppm            # open out.ppm in any image viewer

# Carya:
module load CUDA
nvcc -O2 -o raytracer raytracer.cu
srun --gres=gpu:1 -t 00:05:00 ./raytracer out.ppm
```

## Your Task

`raytracer.cu` contains a **complete, working CPU ray tracer** (spheres, diffuse shading, a checkerboard floor). Your job is the GPU port — three `TODO`s:

1. Mark the math/tracing helpers so they can run on the device (one keyword!)
2. Write `renderKernel` — it's ~5 lines once you realize it's just Workshop 2's index math wrapped around the existing `tracePixel`
3. Host side: allocate/copy/launch/free (the same dance as the blur)

The program renders on CPU, renders on GPU, diffs the two framebuffers, and prints timings.

**Solution in [`solution/`](solution/).** Race a neighbor to a PASS instead.
