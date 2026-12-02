# Conda-forge recipe draft

This directory is a staging draft for
[ZEISS/pylibczirw#143](https://github.com/ZEISS/pylibczirw/issues/143).

The recipe uses the PyPI 7.0.0 source distribution with its verified SHA-256.
Unlike the Git tag, this archive has Python package version `7.0.0`, includes
the native submodule sources, and does not require Git LFS downloads.

[The build patch](0001-use-conda-build-dependencies.patch) adds a conda-only
build path. It uses conda's compiler activation, CMake arguments, Eigen,
libcurl, zstd, and pybind11 instead of vcpkg, Homebrew, or dependency downloads.
It also honors the selected MSVC runtime, using the dynamic runtime for conda.
The upstream wheel-build paths remain unchanged.

A second source patch includes `<locale>` explicitly where libCZI uses
`std::wstring_convert`, as required by newer macOS C++ standard libraries.

The recipe tests both the installed distribution version and a lossless CZI
write/read roundtrip. Recipe lint, package build, and clean-install tests passed
on Windows x64 with Python 3.13 (free-threaded) and NumPy 2.2, and on Linux x64
in the conda-forge container with Python 3.13 and NumPy 2.2. macOS builds still
need validation before claiming support on that platform.

## Local test

On Windows, run these commands from the staged-recipes repository root with
Visual Studio C++ build tools installed:

```powershell
conda create -n pylibczirw-build --override-channels -c conda-forge -y conda-build conda-smithy
conda activate pylibczirw-build
conda-smithy recipe-lint --conda-forge recipes\pylibczirw
conda build recipes\pylibczirw -m .ci_support\win64.yaml --python 3.13 --numpy 2.2 --override-channels -c conda-forge --output-folder .\conda-output --no-anaconda-upload
```

The repository's Windows variant selects the conda-forge C standard library.
The explicit NumPy variant avoids conda-build's default NumPy 1.26 pin, which
is incompatible with Python 3.13. No Git LFS or vcpkg environment overrides
are needed.

Create a clean environment and install the local package. Index the output
channel and prefer it over conda-forge so the test uses the new build:

```powershell
conda index .\conda-output
conda create -n pylibczirw-test --override-channels --strict-channel-priority -c .\conda-output -c conda-forge -y pylibczirw=7.0.0
conda run -n pylibczirw-test python -c "from importlib.metadata import version; from pylibCZIrw import czi; assert version('pylibCZIrw') == '7.0.0'; print(czi.__file__)"
conda run -n pylibczirw-test python recipes\pylibczirw\run_test.py
```

## Manual Linux and macOS CI

[Test pylibczirw recipe](../../.github/workflows/pylibczirw-recipe-test.yml)
runs only when manually triggered. It builds Linux x64 in the conda-forge
container and macOS Intel and Apple Silicon on native GitHub-hosted runners.
Each build uses Python 3.13 and NumPy 2.2 with the repository's platform variant.

Push the workflow, its helper script, and recipe changes to your fork. The
workflow must be present on the fork's default branch for manual dispatch.
Enable GitHub Actions in the fork if needed, then select **Actions > Test
pylibczirw recipe > Run workflow** and choose the branch to test.

Each job runs recipe lint and package tests, then installs the local package
in a fresh environment and checks its provenance, imports, version, and CZI
write/read roundtrip. Packages and logs are available as workflow artifacts
for 14 days; failure logs are uploaded too. No package publishing or upload
credentials are configured.

The final submission should be placed in your fork of
`conda-forge/staged-recipes`, under `recipes/pylibczirw/`, and opened as a pull
request there. A feedstock will be created by conda-forge after acceptance.

