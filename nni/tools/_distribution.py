# Copyright (c) Microsoft Corporation.
# Licensed under the MIT license.

"""Distribution metadata without a runtime dependency on setuptools."""

try:
    from importlib.metadata import PackageNotFoundError, version
except ImportError:  # Python 3.7: use the backport.
    from importlib_metadata import PackageNotFoundError, version
