# Building working env using Conda

## Installing

<!-- The runtime dependencies can be installed by running:
```
conda create -n pytorch3d python=3.9
conda activate pytorch3d
conda install pytorch torchvision pytorch-cuda -c pytorch -c nvidia
conda install -c iopath iopath
```

Make sure Visual Sudio 2022 is installed with "Desktop development with C++"
(tested version: Visual Sudio Community 2022 -> 17.14.21)
```
cd pytorch3d
python build_with_torch.py install
``` -->

The runtime dependencies can be installed by running:
```
conda create -n pytorch3d python=3.9
conda activate pytorch3d
pip install torch==2.7.1 torchvision torchaudio --index-url https://download.pytorch.org/whl/cu128
conda install -c iopath iopath
```

<!-- And then:
```
python build_with_torch.py install
``` -->

And then:
```
./build.sh
```

**For RTX 6000 Ada (compute capability 8.9)**, use the following script instead:
```
./build_6000.sh
```

## Testing

Test installation by running:
```
python verify_gpu.py
```
