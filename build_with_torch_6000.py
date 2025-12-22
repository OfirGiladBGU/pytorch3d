#!/usr/bin/env python
"""
Build script that imports torch before running setup.py
This ensures torch is available in the environment before installation begins.
"""

import sys
import os


def build_with_torch(setup_args=None):
    """
    Main build function that verifies torch is available, then runs setup.py
    
    Args:
        setup_args: List of arguments to pass to setup.py (e.g., ['install', 'develop'])
                   If None, uses sys.argv[1:]
    """
    try:
        # Import torch to verify it's available
        import torch
        print(f"✓ PyTorch {torch.__version__} is available")
        print(f"✓ CUDA available: {torch.cuda.is_available()}")
        if torch.cuda.is_available():
            print(f"✓ CUDA version: {torch.version.cuda}")
            major, minor = torch.cuda.get_device_capability(0)
            print(f"✓ Device capability: sm{major}{minor}")
    except ImportError as e:
        print(f"✗ Error: PyTorch is not installed!")
        print(f"  Please install PyTorch first: pip install torch")
        raise

    # Prepare environment for CUDA build
    print("\n" + "="*60)
    print("Preparing environment for CUDA build...")
    print("="*60 + "\n")

    import shutil
    cuda_home = os.environ.get("CUDA_HOME")
    if not cuda_home:
        if os.path.isdir("/usr/local/cuda"):
            os.environ["CUDA_HOME"] = "/usr/local/cuda"
            cuda_home = "/usr/local/cuda"
    print(f"CUDA_HOME: {cuda_home}")

    # Set arch list from device capability (preserve if already set by shell)
    arch_list_set_externally = "TORCH_CUDA_ARCH_LIST" in os.environ
    try:
        import torch
        if torch.cuda.is_available():
            major, minor = torch.cuda.get_device_capability(0)
            # Format: "8.9" for Ada (RTX 6000), "8.0" for Ampere, etc.
            arch_str = f"{major}.{minor}"
            if not arch_list_set_externally:
                os.environ["TORCH_CUDA_ARCH_LIST"] = arch_str
            os.environ["FORCE_CUDA"] = "1"
            current_arch = os.environ.get('TORCH_CUDA_ARCH_LIST', 'not set')
            print(f"TORCH_CUDA_ARCH_LIST: {current_arch}" + 
                  (" (from shell)" if arch_list_set_externally else " (auto-detected)"))
            print(f"FORCE_CUDA: 1")
    except Exception as e:
        print(f"Warning: Could not auto-detect CUDA arch: {e}")
        print(f"         Will use PyTorch defaults (may fail on Ada GPUs)")
        pass

    # Execute setup.py code directly
    print("\n" + "="*60)
    print("Running setup.py...")
    print("="*60 + "\n")
    
    # Get setup.py path and run it with arguments
    if setup_args is None:
        setup_args = sys.argv[1:]
    
    # Modify sys.argv to include the arguments for setup.py
    sys.argv = ["setup.py"] + setup_args
    
    # Get the directory where setup.py is located
    setup_dir = os.path.dirname(os.path.abspath(__file__))
    setup_file = os.path.join(setup_dir, "setup.py")
    
    # Execute setup.py directly
    with open(setup_file) as f:
        code = f.read()
        exec(code, {'__name__': '__main__', '__file__': setup_file})


if __name__ == "__main__":
    build_with_torch()
