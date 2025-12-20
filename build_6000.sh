#!/usr/bin/env bash
set -euo pipefail

# Build PyTorch3D for RTX 6000 Ada (sm89) with GPU support in the pc2 conda env
# This script assumes Torch==2.7.1+cu128 is active and RTX 6000 Ada is available.

PYTHON="/home/ofirgila/.conda/envs/pc2/bin/python"
PIP="$PYTHON -m pip"
REPO_DIR="$(cd "$(dirname "$0")" && pwd)"

echo "========================================"
echo "Building PyTorch3D for RTX 6000 Ada"
echo "========================================"
echo "Repo: $REPO_DIR"

echo ""
echo "Checking Torch/CUDA in pc2 env..."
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

# Set CUDA_HOME if not set
if [[ -z "${CUDA_HOME:-}" ]]; then
  if [[ -d "/usr/local/cuda" ]]; then
    export CUDA_HOME="/usr/local/cuda"
  fi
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

# For PyTorch CUDA arch list, use format without dot (e.g., 89 not 8.9)
ARCH_NO_DOT="${SM_ARCH//./}"
export TORCH_CUDA_ARCH_LIST="$ARCH_NO_DOT"
export FORCE_CUDA=1

echo ""
echo "CUDA_HOME=${CUDA_HOME:-unset}"
echo "TORCH_CUDA_ARCH_LIST=$TORCH_CUDA_ARCH_LIST"
echo ""

cd "$REPO_DIR"

# Clean previous build artifacts
echo "Cleaning previous build artifacts..."
rm -rf build/ pytorch3d.egg-info
find . -type d -name __pycache__ -exec rm -rf {} + 2>/dev/null || true

echo ""
echo "Uninstalling any existing pytorch3d..."
$PIP uninstall -y pytorch3d || true

echo ""
echo "========================================"
echo "Building PyTorch3D using build_with_torch.py..."
echo "========================================"
$PYTHON build_with_torch.py install

echo ""
echo "========================================"
echo "Verifying GPU extension load..."
echo "========================================"
$PYTHON - <<'PY'
import torch
import pytorch3d
try:
    import pytorch3d._C
    print('✓ pytorch3d._C loaded')
    print('✓ CUDA available:', torch.cuda.is_available())
except Exception as e:
    print('✗ Failed to load pytorch3d._C:', e)
    raise

from pytorch3d.renderer import PointsRasterizer, PointsRasterizationSettings
from pytorch3d.structures import Pointclouds
from pytorch3d.renderer.cameras import PerspectiveCameras
import torch

device = torch.device('cuda' if torch.cuda.is_available() else 'cpu')
print(f'✓ Testing on device: {device}')

if torch.cuda.is_available():
    print(f'✓ GPU: {torch.cuda.get_device_name(0)}')

points = torch.randn(1, 1000, 3, device=device)
pc = Pointclouds(points=points)
cameras = PerspectiveCameras(device=device)
settings = PointsRasterizationSettings(image_size=64, radius=0.01, points_per_pixel=8)
rasterizer = PointsRasterizer(cameras=cameras, raster_settings=settings)
frag = rasterizer(pc)
print('✓ Rasterization test passed on', device)
PY

echo ""
echo "========================================"
echo "✓ Done. PyTorch3D built with CUDA support for RTX 6000 Ada"
echo "========================================"
