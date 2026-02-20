#!/usr/bin/env bash
set -euo pipefail

WORKSPACE="/home/kavia/workspace/code-generation/dvedice_kavia_vijay-45-863/Observability&ArtifactsStore(Database)"
VENV="${WORKSPACE}/.venv"
cd "${WORKSPACE}"
# source venv helper if present
[ -f "${VENV}/bin/observability_env.sh" ] && . "${VENV}/bin/observability_env.sh"
mkdir -p tests
cat > tests/test_smoke.py <<'PY'
import os, time, subprocess, requests, socket

def port_free(host, port):
    with socket.socket(socket.AF_INET, socket.SOCK_STREAM) as s:
        try:
            s.bind((host, port)); return True
        except Exception:
            return False

def start_server(logpath, host='127.0.0.1', port=8000):
    python_bin = os.path.join(os.getcwd(), '.venv', 'bin', 'python')
    env = os.environ.copy()
    env['HOST'] = host
    env['PORT'] = str(port)
    logfile = open(logpath, 'wb')
    p = subprocess.Popen([python_bin, 'src/app.py'], stdout=logfile, stderr=logfile, env=env)
    return p, logfile

def test_health_endpoint(tmp_path):
    host='127.0.0.1'; port=8000
    assert port_free(host, port)
    logpath = str(tmp_path / 'server.log')
    p, logfile = start_server(logpath, host, port)
    try:
        for _ in range(20):
            try:
                r = requests.get(f'http://{host}:{port}/health', timeout=1)
                if r.status_code == 200:
                    break
            except Exception:
                time.sleep(0.5)
        r = requests.get(f'http://{host}:{port}/health', timeout=2)
        assert r.status_code == 200 and r.json().get('healthy') is True
    finally:
        p.terminate()
        try:
            p.wait(timeout=5)
        except Exception:
            p.kill()
        logfile.close()
PY

# Run pytest using venv pytest binary
if [ ! -x "${VENV}/bin/pytest" ]; then
  echo "ERROR: ${VENV}/bin/pytest not found or not executable" >&2
  exit 2
fi
"${VENV}/bin/pytest" -q tests/test_smoke.py::test_health_endpoint
