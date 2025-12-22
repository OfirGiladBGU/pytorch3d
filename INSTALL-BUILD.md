# PyTorch3D Install + Verify (Short Guide)

## Build (standard, independent of source dir)
- RTX 2080: `build_2080.sh` → uses `build_with_torch_2080.py`
- RTX 6000 Ada: `build_6000.sh` → uses `build_with_torch_6000.py`

Usage:
```bash
./build_2080.sh    # or ./build_6000.sh
```

## Build (editable, for development)
- RTX 2080: `editable_build_2080.sh` (uses `pip install -e .`; depends on source dir path)

Usage:
```bash
./editable_build_2080.sh
```

## Runtime environment (required before import)
Set torch runtime libraries on PATH:
```bash
export LD_LIBRARY_PATH=$(python -c "import torch, os; print(os.path.join(os.path.dirname(torch.__file__), 'lib'))"):$LD_LIBRARY_PATH
```
Add the same line to `~/.bashrc` for permanence if desired.

## Verify GPU works
```bash
bash ./verify_gpu_fresh.sh
```
The wrapper avoids importing from the source tree and confirms CUDA kernels run (e.g., rasterization).

## Notes
- Standard installs are copied into site-packages and are independent of the repo folder. You can rename/move the source directory after install.
- Editable installs symlink to the repo folder; renaming/moving the folder breaks the install (re-run the editable build to fix).
- Architecture is auto-detected at build time (2080 → sm_75 / 7.5, 6000 Ada → sm_89 / 8.9).

Updated: December 22, 2025
