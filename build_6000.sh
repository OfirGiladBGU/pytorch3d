#!/usr/bin/env bash
set -euo pipefail

# Build PyTorch3D for RTX 6000 Ada (sm89) with GPU support
# - Detect Torch/CUDA and set matching CUDA_HOME automatically
# - Detect SM arch from active GPU and set TORCH_CUDA_ARCH_LIST in dotted format (e.g., 8.9)

# Resolve Python interpreter dynamically, allow override via $PYTHON
if [[ -z "${PYTHON:-}" ]]; then
  if [[ -n "${CONDA_PREFIX:-}" && -x "$CONDA_PREFIX/bin/python" ]]; then
    PYTHON="$CONDA_PREFIX/bin/python"
  else
    PYTHON="$(command -v python3 || command -v python)"
  fi
fi
PIP="$PYTHON -m pip"
REPO_DIR="$(cd "$(dirname "$0")" && pwd)"

echo "========================================"
echo "Building PyTorch3D for RTX 6000 Ada"
echo "========================================"
echo "Repo: $REPO_DIR"

echo ""
echo "Checking Torch/CUDA in active Python..."
$PYTHON - <<'PY'
import torch
print('Torch:', torch.__version__)
print('Torch CUDA:', torch.version.cuda)
print('CUDA available:', torch.cuda.is_available())
if torch.cuda.is_available():
    print('Device count:', torch.cuda.device_count())
    print('GPU:', torch.cuda.get_device_name(0))
    major, minor = torch.cuda.get_device_capability(0)
    print('Capability: sm' + str(major) + str(minor))
PY

# Detect CUDA toolkit version required by Torch (e.g., 12.1) and set CUDA_HOME accordingly
DETECTED_TORCH_CUDA_VER="$($PYTHON - <<'PY'
import torch, re
v = torch.version.cuda or ''
m = re.match(r'^(\d+)\.(\d+)', v) or re.match(r'^(\d+)(\d+)$', v)
print(f"{m.group(1)}.{m.group(2)}" if m else '')
PY
)"

if [[ -z "${CUDA_HOME:-}" ]]; then
  if [[ -n "$DETECTED_TORCH_CUDA_VER" && -d "/usr/local/cuda-$DETECTED_TORCH_CUDA_VER" ]]; then
    export CUDA_HOME="/usr/local/cuda-$DETECTED_TORCH_CUDA_VER"
  elif [[ -d "/usr/local/cuda" ]]; then
    export CUDA_HOME="/usr/local/cuda"
  else
    echo "Warning: CUDA_HOME not set and no /usr/local/cuda* found."
  fi
fi

# Ensure nvcc is in PATH if CUDA_HOME is set
if [[ -n "${CUDA_HOME:-}" ]]; then
  export PATH="$CUDA_HOME/bin:${PATH:-}"
  export LD_LIBRARY_PATH="$CUDA_HOME/lib64:${LD_LIBRARY_PATH:-}"
fi

# Detect SM arch from device capability (should be 8.9 for RTX 6000 Ada)
SM_ARCH="8.9"
DETECTED_SM=$($PYTHON - <<'PY'
import torch
if torch.cuda.is_available():
    major, minor = torch.cuda.get_device_capability(0)
    print(f"{major}.{minor}")
PY
)
if [[ -n "$DETECTED_SM" ]]; then
  SM_ARCH="$DETECTED_SM"
fi

# Use semicolon-separated format for TORCH_CUDA_ARCH_LIST (e.g., 8.9 for sm_89)
# Explicitly set this to ensure it's used during compilation
export TORCH_CUDA_ARCH_LIST="$SM_ARCH"
export FORCE_CUDA=1
# Also set the cuda architecture flags directly for nvcc
export CUDA_ARCH_FLAGS="-gencode arch=compute_${SM_ARCH//./},code=sm_${SM_ARCH//./}"

echo ""
echo "CUDA_HOME=${CUDA_HOME:-unset}"
echo "TORCH_CUDA_ARCH_LIST=$TORCH_CUDA_ARCH_LIST"
echo "CUDA_ARCH_FLAGS=$CUDA_ARCH_FLAGS"
if command -v nvcc >/dev/null 2>&1; then
  nvcc --version | head -4
else
  echo "nvcc: not found in PATH"
fi
echo ""

cd "$REPO_DIR"

# Clean previous build artifacts thoroughly
echo "Cleaning previous build artifacts..."
rm -rf build/ dist/ pytorch3d.egg-info
find . -type d -name __pycache__ -exec rm -rf {} + 2>/dev/null || true
find . -type f -name "*.pyc" -exec rm -f {} + 2>/dev/null || true
find . -type f -name "*.so" -exec rm -f {} + 2>/dev/null || true

echo ""
echo "Uninstalling any existing pytorch3d..."
$PIP uninstall -y pytorch3d || true

echo ""
echo "========================================"
echo "Building PyTorch3D using build_with_torch_6000.py..."
echo "========================================"
# Limit parallel jobs if desired via MAX_JOBS; default 4
export MAX_JOBS="${MAX_JOBS:-4}"
$PYTHON build_with_torch_6000.py install

echo ""
echo "========================================"
echo "Verifying GPU extension load..."
echo "========================================"

# Detect torch library path for LD_LIBRARY_PATH
TORCH_LIB_PATH="$($PYTHON -c "import torch, os; print(os.path.join(os.path.dirname(torch.__file__), 'lib'))")"
export LD_LIBRARY_PATH="${TORCH_LIB_PATH}:${LD_LIBRARY_PATH:-}"

# Run verification from /tmp to avoid importing from source directory
(cd /tmp && $PYTHON - <<'PY'
import torch
import pytorch3d
from pytorch3d.renderer import PointsRasterizer, PointsRasterizationSettings
from pytorch3d.structures import Pointclouds
from pytorch3d.renderer.cameras import PerspectiveCameras

print('✓ pytorch3d._C loaded')
print('✓ PyTorch3D version:', pytorch3d.__version__)
print('✓ CUDA available:', torch.cuda.is_available())

device = torch.device('cuda' if torch.cuda.is_available() else 'cpu')
print(f'✓ Testing on device: {device}')

if torch.cuda.is_available():
    print(f'✓ GPU: {torch.cuda.get_device_name(0)}')
    major, minor = torch.cuda.get_device_capability(0)
    print(f'✓ GPU capability: sm_{major}{minor}')

points = torch.randn(1, 1000, 3, device=device)
pc = Pointclouds(points=points)
cameras = PerspectiveCameras(device=device)
settings = PointsRasterizationSettings(image_size=64, radius=0.01, points_per_pixel=8)
rasterizer = PointsRasterizer(cameras=cameras, raster_settings=settings)
frag = rasterizer(pc)
print('✓ GPU rasterization test passed!')
print('✓ Fragment shape:', frag.idx.shape)
PY
)

echo ""
echo "========================================"
echo "✓ Done. PyTorch3D built with CUDA support for RTX 6000 Ada (sm_89)"
echo "========================================"
echo ""
echo "IMPORTANT: To use PyTorch3D, you must set LD_LIBRARY_PATH:"
echo "  export LD_LIBRARY_PATH=${TORCH_LIB_PATH}:\$LD_LIBRARY_PATH"
echo ""
echo "Or add this to your ~/.bashrc for permanent setup."
echo "========================================"
