#!/bin/bash

cd /home/docker/actions-runner || exit 1

ARCH=$(dpkg --print-architecture)
LABELS="linux,${ARCH},cse"
INSTANCE_ID=0

while [[ $# -gt 0 ]]; do
    case $1 in
    -o | --owner)
        shift
        OWNER="$1"
        ;;
    -r | --repo)
        shift
        REPO="$1"
        ;;
    -t | --token)
        shift
        TOKEN="$1"
        ;;
    --type)
        shift
        TYPE="$1"
        if [[ -n "$TYPE" ]]; then
            LABELS="$LABELS,$TYPE"
        fi
        ;;
    -i | --instance-id)
        shift
        INSTANCE_ID="$1"
        ;;
    -h | --hostname)
        shift
        HOSTNAME="$1"
        ;;
    *)
        echo "Unknown option: $1"
        exit 1
        ;;
    esac
    shift
done

RUNNER_NAME="runner-$ARCH-$HOSTNAME"
if [[ -n "${TYPE:-}" ]]; then
    RUNNER_NAME="$RUNNER_NAME-$TYPE"
fi
if [[ "${INSTANCE_ID:-}" -gt 0 ]]; then
    RUNNER_NAME="$RUNNER_NAME-$INSTANCE_ID"
fi

if [[ "${TYPE:-}" == "ci" && -n "${MBX_CACHE_DIR:-}" ]]; then
    export PATH="$HOME/.local/share/mbx/bin:$PATH"
    export MBX_SHIMS_DIR="$HOME/.local/share/mbx/compiler-shims"
    export MBX_TARGET_VIEWS=0
    # Keep Docker's per-runner CPU limits instead of a shared mbx permit pool.
    export MBX_SCHEDULER=0
fi

if [[ ! -f .runner ]]; then
    ./config.sh --url https://github.com/"$OWNER"/"$REPO" --token "$TOKEN" --name "$RUNNER_NAME" --replace --labels "$LABELS" --unattended || exit $?
fi

# Let the runner launcher forward Docker's stop signal to the listener.
export RUNNER_MANUALLY_TRAP_SIG=1
exec ./run.sh
