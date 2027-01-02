#!/bin/bash

# Env-driven plain ansible-playbook provisioning (no prudentia, no hardcoded
# hosts/passwords). Required env: REMOTE_HOST. Optional: BOX_NAME,
# BOX_DEPLOY_USER, BOX_DEPLOY_PASS, BOX_PROVIDER, ENVIRONMENT.

WORKSPACE=$(
  cd "$(dirname "$0")" || exit 1
  pwd
)

BOX_PLAYBOOK=$WORKSPACE/box.yml
BOX_NAME=${BOX_NAME:-auto_ssh_box}
BOX_ADDRESS=${REMOTE_HOST:-}
BOX_USER=${BOX_DEPLOY_USER:-ubuntu}
BOX_PWD=${BOX_DEPLOY_PASS:-}
BOX_PROVIDER=${BOX_PROVIDER:-}
ENVIRONMENT=${ENVIRONMENT:-default}
BOX_TARGET=${BOX_TARGET:-$(grep "hosts:" $BOX_PLAYBOOK | head -1 | awk {'print $2'})}

# Write safe shell scripts
set -euf -o pipefail

if [[ -z "$BOX_ADDRESS" ]]; then
  echo "Usage: REMOTE_HOST=<host|inventory-file|inventory-dir> $0"
  exit 1
fi

readonly TMP_INVENTORY="/tmp/$$.inventory"
readonly TMP_DIR="/tmp"
trap 'rm -rf ${TMP_DIR}/$$.inventory' EXIT SIGHUP SIGINT SIGQUIT SIGTERM

if [[ -d $BOX_ADDRESS ]] || [[ -f $BOX_ADDRESS ]]; then
    echo "$BOX_ADDRESS used as inventory"
    BOX_INVENTORY=$BOX_ADDRESS
else
    echo "$BOX_ADDRESS used as direct address of the host, generating temporary inventory"
    BOX_INVENTORY=$TMP_INVENTORY
    echo "[${BOX_TARGET}]" > "$TMP_INVENTORY"
    if [[ -n "$BOX_PWD" ]]; then
      echo "${BOX_ADDRESS} ansible_user=${BOX_USER} ansible_password=${BOX_PWD}" >> "$TMP_INVENTORY"
    else
      echo "${BOX_ADDRESS} ansible_user=${BOX_USER}" >> "$TMP_INVENTORY"
    fi
    cat "$TMP_INVENTORY"
fi

ansible-playbook "$BOX_PLAYBOOK" \
-v \
-i "$BOX_INVENTORY" \
-e box_address="${BOX_ADDRESS}" \
-e box_provider="$BOX_PROVIDER" \
-e env="$ENVIRONMENT"

# --tags "configuration,packages"
# --skip-tags "packages"
