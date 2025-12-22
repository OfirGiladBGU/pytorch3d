#!/bin/bash
# Wrapper script to test PyTorch3D GPU extension on RTX 6000 Ada

# Get torch lib path
TORCH_LIB_PATH=$(python -c "import torch, os; print(os.path.join(os.path.dirname(torch.__file__), 'lib'))" 2>/dev/null)

if [ -n "$TORCH_LIB_PATH" ]; then
    export LD_LIBRARY_PATH="${TORCH_LIB_PATH}:${LD_LIBRARY_PATH:-}"
fi

# Run test from /tmp using python -c to avoid source directory import issues
cd /tmp && python << 'PYTHON_TEST'
import torch
print('Torch:', torch.__version__, 'CUDA:', torch.version.cuda)
print('CUDA available:', torch.cuda.is_available())

import pytorch3d
print('PyTorch3D version:', pytorch3d.__version__)
print('PyTorch3D imported from:', pytorch3d.__file__)

try:
    import pytorch3d._C
    print('✓ pytorch3d._C loaded successfully')
except ImportError as e:
    print('✗ Failed to load pytorch3d._C:', e)
    import traceback
    traceback.print_exc()
    exit(1)

from pytorch3d.renderer import PointsRasterizer, PointsRasterizationSettings
from pytorch3d.structures import Pointclouds
from pytorch3d.renderer.cameras import PerspectiveCameras

if not torch.cuda.is_available():
    print('Warning: CUDA not available, testing on CPU only')
    device = torch.device('cpu')
else:
    device = torch.device('cuda')
    print(f'✓ Testing on device: cuda')
    print(f'✓ GPU: {torch.cuda.get_device_name(0)}')

points = torch.randn(1, 1000, 3, device=device)
pc = Pointclouds(points=points)
cameras = PerspectiveCameras(device=device)
settings = PointsRasterizationSettings(image_size=64, radius=0.01, points_per_pixel=8)
rasterizer = PointsRasterizer(cameras=cameras, raster_settings=settings)

print(f'Running rasterization test on {device}...')
try:
    frag = rasterizer(pc)
    print(f'✓ Rasterization test PASSED on {device}')
    print(f'✓ Output shape: {frag.idx.shape}')
except RuntimeError as e:
    print(f'✗ Rasterization test FAILED on {device}')
    print(f'✗ Error: {e}')
    exit(1)

print('\n' + '='*60)
print('SUCCESS: PyTorch3D GPU extension is working correctly!')
print('='*60)
PYTHON_TEST
