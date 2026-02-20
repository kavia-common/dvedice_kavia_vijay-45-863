#!/usr/bin/env bash
set -euo pipefail
# Validation script: verify venv imports, start app, wait for /health, fetch evidence, shutdown
WORKSPACE="/home/kavia/workspace/code-generation/dvedice_kavia_vijay-45-863/Observability&ArtifactsStore(Database)"
VENV="${WORKSPACE}/.venv"
HOST=127.0.0.1
PORT=8000
LOG="${WORKSPACE}/validation_server.log"
cd "${WORKSPACE}"
# Ensure venv python exists
if [ ! -x "${VENV}/bin/python" ]; then
  echo "${VENV}/bin/python not found or not executable" >&2
  exit 2
fi
# verify imports (flask and requests) — fail with clear message
if ! "${VENV}/bin/python" -c "import flask, requests" >/dev/null 2>&1; then
  echo 'Dependencies missing or venv broken; ensure install step completed' >&2
  exit 2
fi
# source venv helper defensively if present
[ -f "${VENV}/bin/observability_env.sh" ] && . "${VENV}/bin/observability_env.sh"
# check port availability
if ss -ltn | awk '{print $4}' | grep -q ":${PORT}$"; then
  echo "Port ${PORT} in use" >&2
  exit 4
fi
# start app directly (no flask CLI), capture logs
: >"${LOG}" || true
"${VENV}/bin/python" src/app.py >"${LOG}" 2>&1 &
PID=$!
# ensure background process started
sleep 0.1
if ! kill -0 ${PID} >/dev/null 2>&1; then
  echo "Failed to start server; tail of log:" >&2
  tail -n 200 "${LOG}" >&2 || true
  exit 5
fi
# wait for readiness (10 seconds total)
READY=1
for i in {1..20}; do
  if curl -sS --fail "http://${HOST}:${PORT}/health" >/dev/null 2>&1; then READY=0; break; fi
  sleep 0.5
done
if [ ${READY} -ne 0 ]; then
  echo "Server failed to become ready; tail of log:" >&2
  tail -n 200 "${LOG}" >&2 || true
  kill ${PID} >/dev/null 2>&1 || true
  wait ${PID} 2>/dev/null || true
  exit 3
fi
# evidence: print /health and /
curl -sS "http://${HOST}:${PORT}/health" || true
curl -sS "http://${HOST}:${PORT}/" || true
# clean shutdown
kill ${PID} >/dev/null 2>&1 || true
wait ${PID} 2>/dev/null || true
