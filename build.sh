#!/usr/bin/env bash
set -euo pipefail

# Build PyTorch3D with GPU support in the pc2 conda env (Torch CUDA 12.8)
# This script assumes the repo is this folder and Torch==2.7.1+cu128 is active.

PYTHON="/home/ofirgila/.conda/envs/pc2/bin/python"
PIP="$PYTHON -m pip"
REPO_DIR="$(cd "$(dirname "$0")" && pwd)"

echo "Repo: $REPO_DIR"

echo "Checking Torch/CUDA in pc2 env..."
$PYTHON - <<'PY'
import torch
print('Torch:', torch.__version__)
print('Torch CUDA:', torch.version.cuda)
print('CUDA available:', torch.cuda.is_available())
if torch.cuda.is_available():
    print('Device count:', torch.cuda.device_count())
    print('Capability:', torch.cuda.get_device_capability(0))
PY

# Set CUDA_HOME if not set
if [[ -z "${CUDA_HOME:-}" ]]; then
  if [[ -d "/usr/local/cuda" ]]; then
    export CUDA_HOME="/usr/local/cuda"
  fi
fi

# Detect SM arch from device capability (defaults to 7.5)
SM_ARCH="7.5"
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
export TORCH_CUDA_ARCH_LIST="$SM_ARCH"
export FORCE_CUDA=1

echo "CUDA_HOME=${CUDA_HOME:-unset}"
echo "TORCH_CUDA_ARCH_LIST=$TORCH_CUDA_ARCH_LIST"

cd "$REPO_DIR"

# Clean previous build artifacts
rm -rf build/ pytorch3d.egg-info

echo "Uninstalling any existing pytorch3d..."
$PIP uninstall -y pytorch3d || true

echo "Installing PyTorch3D (editable) with GPU extensions (no build isolation)..."
$PIP install -v -e . --no-build-isolation

echo "Verifying GPU extension load..."
$PYTHON - <<'PY'
import torch
import pytorch3d
try:
    import pytorch3d._C
    print('✓ pytorch3d._C loaded')
    print('CUDA available:', torch.cuda.is_available())
except Exception as e:
    print('✗ Failed to load pytorch3d._C:', e)
    raise
from pytorch3d.renderer import PointsRasterizer, PointsRasterizationSettings
from pytorch3d.structures import Pointclouds
from pytorch3d.renderer.cameras import PerspectiveCameras
import torch

device = torch.device('cuda' if torch.cuda.is_available() else 'cpu')
points = torch.randn(1, 1000, 3, device=device)
pc = Pointclouds(points=points)
cameras = PerspectiveCameras(device=device)
settings = PointsRasterizationSettings(image_size=64, radius=0.01, points_per_pixel=8)
rasterizer = PointsRasterizer(cameras=cameras, raster_settings=settings)
frag = rasterizer(pc)
print('✓ Rasterization OK on', device)
PY

echo "Done. PyTorch3D built with CUDA support."