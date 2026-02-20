#!/usr/bin/env bash
set -euo pipefail
WORKSPACE="/home/kavia/workspace/code-generation/dvedice_kavia_vijay-45-863/Observability&ArtifactsStore(Database)"
VENV="${WORKSPACE}/.venv"
cd "${WORKSPACE}"
VENV_PY="${VENV}/bin/python"
VENV_PIP="${VENV}/bin/pip"
if [ ! -x "${VENV_PY}" ]; then python3 -m venv "${VENV}"; "${VENV_PY}" -m pip install --upgrade pip setuptools wheel --no-cache-dir; fi
if "${VENV_PY}" -c "import flask,requests,pytest" >/dev/null 2>&1; then exit 0; fi
if [ -f requirements.txt ]; then
  "${VENV_PIP}" install --no-cache-dir -r requirements.txt || { echo 'pip install failed' >&2; "${VENV_PIP}" --version >&2 || true; exit 2; }
fi
"${VENV_PY}" -c "import flask,requests,pytest" || { echo 'pip install failed or imports missing' >&2; exit 2; }
