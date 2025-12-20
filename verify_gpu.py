#!/usr/bin/env python
import torch
print('Torch:', torch.__version__, 'CUDA:', torch.version.cuda)
print('CUDA available:', torch.cuda.is_available())
from pytorch3d.structures import Pointclouds
from pytorch3d.renderer import PointsRasterizer, PointsRasterizationSettings
from pytorch3d.renderer.cameras import PerspectiveCameras

if not torch.cuda.is_available():
    raise RuntimeError('CUDA not available; GPU build not active')

device = torch.device('cuda')
points = torch.randn(1, 1000, 3, device=device)
pc = Pointclouds(points=points)
cameras = PerspectiveCameras(device=device)
settings = PointsRasterizationSettings(image_size=64, radius=0.01, points_per_pixel=8)
rasterizer = PointsRasterizer(cameras=cameras, raster_settings=settings)
frag = rasterizer(pc)
print('Rasterization OK. idx shape:', frag.idx.shape)
