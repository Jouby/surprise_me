#!/usr/bin/env bash
#
# Upgrades the PocketBase binary of the Surprise Me instance in place, with a
# backup.
#
# Run on the VPS as root:
#   sudo bash upgrade-pocketbase.sh                       # default version
#   sudo PB_VERSION=0.43.4 bash upgrade-pocketbase.sh     # pin another version
#   sudo PORT=8090 bash upgrade-pocketbase.sh             # force the port
#
# What it does:
#   1) reads the port from the systemd unit (--http=...), unless PORT is set,
#   2) downloads the release zip and checks it against the published checksums,
#   3) stops the service and copies pb_data/ + the old binary to a backup folder,
#   4) swaps the binary, restarts the service and checks /api/health.
# If any step fails once the service is stopped, it puts the old binary and data
# back and starts the service again.
#
# Several PocketBase instances share the VPS, so the script refuses to guess the
# port: checking the wrong one would report a neighbour's health as ours.
#
# Default 0.43.3: CVE-2026-97048 (High, memory exhaustion through multipart
# headers, fixed by the Go 1.27.5 build in 0.43.1), a file handling fix (0.43.2)
# and the fix for the regression it introduced (0.43.3).
set -euo pipefail

# --- Settings (override with environment variables) -------------------------
PB_VERSION="${PB_VERSION:-0.43.3}"
INSTANCE_DIR="${INSTANCE_DIR:-/opt/pocketbase-surprise-me}"
SERVICE_NAME="${SERVICE_NAME:-pocketbase-surprise-me}"
PORT="${PORT:-}"
RUN_USER="${RUN_USER:-pocketbase}"
# GitHub only hosts releases up to v0.40.6 (repository archived on 2026-10-26).
# Later ones are published on ganigeorgiev.com.
if [[ "$(printf '%s\n' "${PB_VERSION}" 0.40.6 | sort -V | tail -n1)" == "0.40.6" ]]; then
  DEFAULT_RELEASE_BASE_URL="https://github.com/pocketbase/pocketbase/releases/download/v${PB_VERSION}"
else
  DEFAULT_RELEASE_BASE_URL="https://ganigeorgiev.com/meta/pocketbase/pocketbase/download/v${PB_VERSION}"
fi
RELEASE_BASE_URL="${RELEASE_BASE_URL:-${DEFAULT_RELEASE_BASE_URL}}"
# ---------------------------------------------------------------------------

die() { echo "!! $*" >&2; exit 1; }

case "$(uname -m)" in
  x86_64) ARCH="amd64" ;;
  aarch64 | arm64) ARCH="arm64" ;;
  armv7l) ARCH="armv7" ;;
  *) die "Unsupported architecture: $(uname -m)" ;;
esac
ZIP="pocketbase_${PB_VERSION}_linux_${ARCH}.zip"

BIN="${INSTANCE_DIR}/pocketbase"
DATA_DIR="${INSTANCE_DIR}/pb_data"
[[ -x "${BIN}" ]] || die "${BIN} not found. Check INSTANCE_DIR."
[[ -d "${DATA_DIR}" ]] || die "${DATA_DIR} not found: refusing to upgrade without a data backup."
id "${RUN_USER}" >/dev/null 2>&1 || die "User ${RUN_USER} not found. Check RUN_USER."
command -v unzip >/dev/null || die "unzip is required (apt install unzip)."

EXEC_START="$(systemctl show -p ExecStart --value "${SERVICE_NAME}")"
[[ "${EXEC_START}" == *"${BIN}"* ]] \
  || die "${SERVICE_NAME} does not run ${BIN}. Check SERVICE_NAME and INSTANCE_DIR."

if [[ -z "${PORT}" && "${EXEC_START}" =~ --http[=\ ][^\ ]*:([0-9]+) ]]; then
  PORT="${BASH_REMATCH[1]}"
fi
[[ -n "${PORT}" ]] || die "No --http port in the ${SERVICE_NAME} unit. Set PORT=..."

health() { curl -fsS --max-time 5 "http://127.0.0.1:${PORT}/api/health" >/dev/null 2>&1; }

CURRENT="$("${BIN}" --version 2>/dev/null | awk '{print $NF}')" || true
echo ">> ${SERVICE_NAME} on :${PORT}: current version ${CURRENT:-unknown}, target ${PB_VERSION}"
if [[ "${CURRENT#v}" == "${PB_VERSION}" ]]; then
  echo ">> Already on ${PB_VERSION}, nothing to do."
  exit 0
fi

WORK="$(mktemp -d)"
trap 'rm -rf "${WORK}"' EXIT

echo ">> Downloading ${ZIP} ..."
curl -fsSL -o "${WORK}/${ZIP}" "${RELEASE_BASE_URL}/${ZIP}"
curl -fsSL -o "${WORK}/checksums.txt" "${RELEASE_BASE_URL}/checksums.txt"
(cd "${WORK}" && grep " ${ZIP}\$" checksums.txt | sha256sum -c -)
unzip -q -o "${WORK}/${ZIP}" pocketbase -d "${WORK}/new"
NEW_VERSION="$("${WORK}/new/pocketbase" --version | awk '{print $NF}')"
[[ "${NEW_VERSION#v}" == "${PB_VERSION}" ]] \
  || die "Downloaded binary reports ${NEW_VERSION}, expected ${PB_VERSION}."

BACKUP_DIR="${INSTANCE_DIR}/backups/pre-${PB_VERSION}-$(date +%Y%m%d-%H%M%S)"
BACKUP_DONE=false

# Runs on any exit between the stop and the successful health check.
rollback() {
  trap - EXIT
  set +e
  echo "!! Upgrade failed. Last logs of ${SERVICE_NAME}:" >&2
  journalctl -u "${SERVICE_NAME}" -n 30 --no-pager >&2
  # Before the backup is complete, the binary and data are still untouched.
  if [[ "${BACKUP_DONE}" == true ]]; then
    echo "!! Restoring the old binary and data." >&2
    systemctl stop "${SERVICE_NAME}"
    install -m 0755 -o "${RUN_USER}" -g "${RUN_USER}" "${BACKUP_DIR}/pocketbase" "${BIN}"
    # The failed data is kept aside, never deleted.
    mv "${DATA_DIR}" "${BACKUP_DIR}/pb_data.failed" \
      && cp -a "${BACKUP_DIR}/pb_data" "${DATA_DIR}"
  fi
  systemctl start "${SERVICE_NAME}"
  for _ in $(seq 1 15); do
    if health; then
      echo "!! ${SERVICE_NAME} is back on ${CURRENT:-the old version}." >&2
      break
    fi
    sleep 2
  done
  health || echo "!! ${SERVICE_NAME} STILL DOWN on :${PORT}. Backup: ${BACKUP_DIR}" >&2
  rm -rf "${WORK}"
  exit 1
}

echo ">> Stopping ${SERVICE_NAME} and backing up to ${BACKUP_DIR} ..."
trap rollback EXIT
trap 'exit 1' INT TERM HUP
systemctl stop "${SERVICE_NAME}"
if health; then
  echo "!! :${PORT} still answers with ${SERVICE_NAME} stopped: wrong port." >&2
  exit 1
fi
mkdir -p "${BACKUP_DIR}"
chmod 700 "${BACKUP_DIR}"
cp -a "${BIN}" "${BACKUP_DIR}/pocketbase"
cp -a "${DATA_DIR}" "${BACKUP_DIR}/pb_data"
BACKUP_DONE=true

install -m 0755 -o "${RUN_USER}" -g "${RUN_USER}" "${WORK}/new/pocketbase" "${BIN}"

echo ">> Starting ${SERVICE_NAME} (PocketBase applies its migrations on start) ..."
systemctl start "${SERVICE_NAME}"

healthy=false
for _ in $(seq 1 15); do
  if health; then
    healthy=true
    break
  fi
  sleep 2
done
if [[ "${healthy}" != true ]]; then
  echo "!! ${SERVICE_NAME} does not answer on :${PORT}." >&2
  exit 1
fi

trap 'rm -rf "${WORK}"' EXIT
echo ">> ${SERVICE_NAME} is up on ${NEW_VERSION}."
echo ">> Backup kept in ${BACKUP_DIR} (delete it once you are happy)."
