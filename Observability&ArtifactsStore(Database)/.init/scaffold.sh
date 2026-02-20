#!/usr/bin/env bash
set -euo pipefail
# Minimal, idempotent scaffolding for workspace project files
WORKSPACE="/home/kavia/workspace/code-generation/dvedice_kavia_vijay-45-863/Observability&ArtifactsStore(Database)"
VENV="${WORKSPACE}/.venv"
HOST=127.0.0.1
PORT=8000
mkdir -p "${WORKSPACE}" && cd "${WORKSPACE}"
mkdir -p src data
# requirements
cat > requirements.txt <<'REQ'
flask
requests
pytest
REQ

# create app with DB path computed locally (ensure data dir exists first)
# ensure data dir exists before resolving path to avoid set -u failures
mkdir -p "${WORKSPACE}/data"
cat > src/app.py <<'PY'
import os
from pathlib import Path
from flask import Flask, jsonify
BASE = Path(__file__).resolve().parent
DB_PATH = BASE.joinpath('..','data','dev.db').resolve()
DB_URL = os.environ.get('DB_URL', f"sqlite:///{DB_PATH}")
app = Flask(__name__)
@app.route('/')
def index():
    return jsonify({"status":"ok","db":DB_URL})
@app.route('/health')
def health():
    return jsonify({"healthy":True})
if __name__ == '__main__':
    host = os.environ.get('HOST', '127.0.0.1')
    port = int(os.environ.get('PORT', '8000'))
    app.run(host=host, port=port)
PY

# compute DB_URL locally to avoid undefined variable under set -u
# use an absolute resolved path for DB file
DB_PATH_LOCAL="$WORKSPACE/data/dev.db"
DB_URL_LOCAL="sqlite:///${DB_PATH_LOCAL}"
cat > .env <<ENV
DB_URL=${DB_URL_LOCAL}
HOST=${HOST}
PORT=${PORT}
ENV

# start helper: source venv helper if present and run app via venv python deterministically
cat > start.sh <<'SH'
#!/usr/bin/env bash
set -euo pipefail
WORKSPACE="/home/kavia/workspace/code-generation/dvedice_kavia_vijay-45-863/Observability&ArtifactsStore(Database)"
VENV="${WORKSPACE}/.venv"
# source venv-scoped helper if present
if [ -f "${VENV}/bin/observability_env.sh" ]; then
  # shellcheck disable=SC1090
  . "${VENV}/bin/observability_env.sh"
fi
export HOST=127.0.0.1
export PORT=8000
cd "${WORKSPACE}"
# prefer venv python, fallback to system python3
PYBIN="${VENV}/bin/python"
if [ ! -x "${PYBIN}" ]; then
  PYBIN="$(command -v python3 || true)"
fi
if [ -z "${PYBIN}" ] || [ ! -x "${PYBIN}" ]; then
  echo "No python interpreter found" >&2
  exit 2
fi
exec "${PYBIN}" src/app.py
SH
chmod +x start.sh

# brief README
cat > README.md <<'MD'
Start the app: source the venv helper if needed: . .venv/bin/observability_env.sh then ./start.sh
DB is sqlite stored at ./data/dev.db
MD
