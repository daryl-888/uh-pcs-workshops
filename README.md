# From Zero to GPU

A three-part, hands-on workshop series by the **UH Parallel Computing Society (PCS)** at the University of Houston. Students go from never having touched a terminal to writing and optimizing their own GPU programs.

**Faculty Advisor:** Dr. Xin Fu, Department of Electrical & Computer Engineering, University of Houston

## The Series

| # | Workshop | What you'll learn | Hardware |
|---|----------|-------------------|----------|
| 1 | [Linux & SSH Bootcamp](01-linux-ssh/) | Terminal survival skills, remote login, the multi-user Unix model | Shared Raspberry Pi 4 (yes, really — 30 people on one Pi) |
| 2 | [CUDA Image Blur](02-cuda-blur/) | GPU programming model, kernels, threads/blocks/grids, memory transfer | Carya cluster or personal NVIDIA GPU |
| 3 | [Parallel Ray Tracer](03-parallel-raytracer/) | Embarrassingly parallel workloads, mapping pixels to threads, performance measurement | Carya cluster or personal NVIDIA GPU |

## Prerequisites

- **Workshop 1:** None. Bring a laptop with an SSH client (built into macOS/Linux terminals and Windows 10+ PowerShell).
- **Workshop 2:** Workshop 1 or basic terminal comfort; C fundamentals (pointers, arrays, loops).
- **Workshop 3:** Workshop 2 — you'll reuse everything from the blur kernel.

## Repository Layout

Each module folder contains a `README.md` with the workshop flow and starter code with `TODO` markers. **Solutions live in each module's `solution/` subfolder — attempt the TODOs before peeking.**

## Getting Access to Carya

UH students can request accounts on the [Carya cluster](https://hpedsi.uh.edu/) through the HPE Data Science Institute. Request access at least a week before Workshop 2.

## Credits

Built by UH PCS officers and members. Special thanks to Dr. Xin Fu (UH ECE) for faculty advising and to the HPE Data Science Institute for cluster access.
