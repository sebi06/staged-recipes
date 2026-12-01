#!/usr/bin/env bash
set -euo pipefail

variant="${1:?Usage: test_pylibczirw.sh <variant>}"
recipe="$PWD/recipes/pylibczirw"
artifacts="$PWD/recipe-test-artifacts"
build_root="${RUNNER_TEMP:-/tmp}/pylibczirw-build"
test_prefix="${RUNNER_TEMP:-/tmp}/pylibczirw-test"
mkdir -p "$artifacts/packages"

conda-smithy recipe-lint --conda-forge "$recipe" 2>&1 | tee "$artifacts/lint.log"
conda build "$recipe" \
  -m ".ci_support/${variant}.yaml" \
  --python 3.13 --numpy 2.2 \
  --override-channels -c conda-forge \
  --croot "$build_root" \
  --output-folder "$artifacts/packages" \
  --no-anaconda-upload 2>&1 | tee "$artifacts/build.log"

conda index "$artifacts/packages" 2>&1 | tee "$artifacts/index.log"
conda create --yes --prefix "$test_prefix" \
  --override-channels --strict-channel-priority \
  -c "$artifacts/packages" -c conda-forge \
  pylibczirw=7.0.0 python=3.13 numpy=2.2 2>&1 | tee "$artifacts/install.log"

export PYLIBCZIRW_TEST_CHANNEL="$artifacts/packages"
{
  conda run --no-capture-output --prefix "$test_prefix" python -c '
import json
import os
import sys
from importlib.metadata import version
from pathlib import Path
import _pylibCZIrw
from pylibCZIrw import czi

prefix = Path(sys.prefix).resolve()
records = list((prefix / "conda-meta").glob("pylibczirw-*.json"))
assert len(records) == 1, records
record = json.loads(records[0].read_text())
channel = Path(os.environ["PYLIBCZIRW_TEST_CHANNEL"]).resolve().as_uri() + "/"
assert record["url"].startswith(channel), record["url"]
assert version("pylibCZIrw") == "7.0.0"
assert Path(czi.__file__).resolve().is_relative_to(prefix), czi.__file__
assert Path(_pylibCZIrw.__file__).resolve().is_relative_to(prefix), _pylibCZIrw.__file__
print("PASS: local package provenance, installed imports, and version 7.0.0")
'
  conda run --no-capture-output --prefix "$test_prefix" python "$recipe/run_test.py"
  echo "PASS: lossless CZI write/read roundtrip"
} 2>&1 | tee "$artifacts/smoke.log"
