url=https://github.com/ZEISS/pylibczirw/tree/copilot/issue-143-publish-conda-forge
# conda-forge implementation checklist (issue #143)

This document is a handover plan for preparing `pylibCZIrw` for conda-forge. The draft recipe in this directory is not yet a validated conda package recipe. Complete the phases in order and update this checklist with findings, test logs, and decisions.

## Goal and expected release flow

For each new `pylibCZIrw` release published to PyPI, conda-forge should be able to build a corresponding package from the release source. Once the feedstock exists, conda-forge's version-update bot should propose recipe updates; maintainers review/merge those updates, after which the package is built and published. This is not an automatic direct upload to Anaconda at PyPI publish time.

## Phase 0 — Confirm the inputs

- [ ] Confirm the canonical upstream repo is `ZEISS/pylibczirw` and the package name is `pylibCZIrw` (conda package name normalized to `pylibczirw`).
- [ ] Confirm release `7.0.0` exists on PyPI and upstream GitHub, and record its PyPI source-distribution URL and SHA-256. Do not rely on an unverified tag or guessed checksum.
- [ ] Download the PyPI sdist and inspect its contents. Confirm it includes `CMakeLists.txt`, `_pylibCZIrw/`, `libs/libCZIrw/`, `libs/pybind11/`, `pylibCZIrw/`, setup metadata, and the license files. The repository uses Git submodules; PyPI packaging must provide their source content for an offline conda build.
- [ ] If the sdist is missing any required source, fix upstream packaging (`MANIFEST.in`/release process), publish or prepare a test sdist, and verify it before proceeding.
- [ ] Record the exact Python support policy from `setup.py` (`>=3.11,<3.15` at time of writing) and choose platforms only after native build feasibility is established.

Useful inspection:

```bash
python -m pip download --no-deps --no-binary=:all: pylibCZIrw==7.0.0
python -m tarfile -l pylibCZIrw-7.0.0.tar.gz
sha256sum pylibCZIrw-7.0.0.tar.gz  # Linux
shasum -a 256 pylibCZIrw-7.0.0.tar.gz  # macOS
```

Compare the calculated digest against the digest published by PyPI. Use the published SHA-256 in the recipe.

## Phase 1 — Make upstream build conda-forge compatible

The existing `setup.py` CMake build selects platform-specific Homebrew/vcpkg paths and can attempt to build/download native dependencies. A conda-forge build must use only source already in the sdist and libraries/toolchains declared as recipe dependencies.

- [ ] Add a clear conda build path or refactor the build to be package-manager agnostic.
- [ ] Honor conda build variables such as `CMAKE_ARGS`, `CMAKE_PREFIX_PATH`, `CC`, `CXX`, `AR`, `RANLIB`, `CFLAGS`, and `CXXFLAGS`.
- [ ] Configure libCZI to consume conda-provided Eigen, curl, OpenSSL, and zlib where applicable. Audit the CMake options in the pinned libCZI submodule revision.
- [ ] Ensure libCZI and pybind11 sources are available from the sdist. Do not clone or download dependencies during the build.
- [ ] Confirm CMake places `_pylibCZIrw` where Python expects it and uses the active build interpreter.
- [ ] Check shared-library linkage and runtime search paths on each platform.
- [ ] Avoid bundling or linking undeclared system libraries.
- [ ] Remove or conditionalize Homebrew, vcpkg, direct dependency downloads, and POSIX-only PATH assumptions without regressing PyPI wheel builds.
- [ ] Add tests for the conda-specific build path.

**Acceptance:** build from the unpacked PyPI sdist in a clean conda-build environment with network access disabled; no vcpkg/Homebrew/dependency downloads; conda compilers and dependencies are used; `_pylibCZIrw` imports successfully.

## Phase 2 — Adapt the staged-recipes recipe

- [ ] Use the PyPI sdist URL, with a verified SHA-256 for the exact `7.0.0` archive.
- [ ] Declare build dependencies: conda compilers, CMake, Ninja/make, and build tools.
- [ ] Declare host dependencies: Python, pip, setuptools, and native libraries required to compile/link.
- [ ] Declare only actual runtime dependencies. Do not assume CMake, pybind11, Eigen, curl, OpenSSL, or zlib are runtime dependencies unless dynamic linkage proves it.
- [ ] Set Python constraints consistent with `setup.py`: `>=3.11,<3.15`.
- [ ] Use the correct SPDX/license identifiers and include required license and notice files.
- [ ] Add package tests: import `pylibCZIrw` and `pylibCZIrw.czi`, plus a bounded CZI create/read smoke test if practical.
- [ ] Claim only platforms and architectures that pass native builds and tests.
- [ ] Add agreed recipe-maintainer GitHub handles.
- [ ] Follow current `conda-forge/staged-recipes` conventions. Keep a separate build script only if necessary.

Example source pattern; confirm the exact PyPI URL and digest:

```yaml
source:
  url: https://pypi.io/packages/source/p/pylibczirw/pylibCZIrw-{{ version }}.tar.gz
  sha256: <verified-pypi-sha256>
```

## Phase 3 — Lint and test

Create a conda-forge tooling environment:

```bash
mamba create -n cf-recipe -c conda-forge -y conda-build boa conda-smithy
mamba activate cf-recipe
conda smithy recipe-lint recipes/pylibczirw
boa build recipes/pylibczirw
```

- [ ] Build Linux first and preserve complete logs.
- [ ] Fix recipe lint, native build, linking, and test failures.
- [ ] Build and test macOS and Windows if they are to be claimed.
- [ ] Inspect package metadata and native-library linkage.
- [ ] Install the result into a clean environment and test imports and CZI operations.
- [ ] Confirm tests run against the installed conda package, not source-tree modules.
- [ ] Copy the validated recipe to `sebi06/staged-recipes/recipes/pylibczirw/`.
- [ ] Open a PR from the fork branch to `conda-forge/staged-recipes`.
- [ ] Link the PR to ZEISS issue #143 and document tested platforms and limitations.

Clean-environment smoke test:

```bash
mamba create -n pylibczirw-check -c ./output -c conda-forge -y pylibczirw
mamba run -n pylibczirw-check python -c \
  \"from pylibCZIrw import czi; print(czi)\"
```

## Phase 4 — Establish future version updates

- [ ] Ask conda-forge maintainers to verify the source URL and bot-update compatibility during staged-recipes review.
- [ ] After acceptance, locate the generated `conda-forge/pylibczirw-feedstock`.
- [ ] Confirm recipe maintainers have normal feedstock review permissions.
- [ ] Verify the initial `7.0.0` recipe and source/checksum migration.
- [ ] When the next PyPI version is released, review the bot-created feedstock update PR. Check version, URL, checksum, CI, and platform coverage.
- [ ] Merge only after checks pass.
- [ ] Verify the package is available from conda-forge and test it on every claimed platform.
- [ ] Add a conda-forge installation command and badge to the ZEISS README after publication.
- [ ] Update issue #143 with staged-recipes PR, feedstock, tested platforms, and remaining limitations.

## Completion criteria

- [ ] The staged-recipes PR is accepted and a feedstock exists.
- [ ] The current PyPI version is published and installable from conda-forge.
- [ ] The feedstock version-update mechanism is verified or its maintainer action is documented.
- [ ] README installation instructions are updated.
- [ ] Issue #143 contains the final recipe/feedstock status and links.