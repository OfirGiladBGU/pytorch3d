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
    except ImportError as e:
        print(f"✗ Error: PyTorch is not installed!")
        print(f"  Please install PyTorch first: pip install torch")
        raise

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
