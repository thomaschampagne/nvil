#!/bin/bash

# Start SSH server (dropbear) on an unprivileged port, host key persisted in $HOME
# Disable with NVIL_SSH_ENABLED=false
if [ "${NVIL_SSH_ENABLED:-true}" = "true" ] && command -v dropbear > /dev/null; then
    mkdir -p "$HOME/.ssh" && chmod 700 "$HOME/.ssh"
    ssh_host_key="$HOME/.ssh/dropbear_ed25519_host_key"
    [ -f "$ssh_host_key" ] || dropbearkey -t ed25519 -f "$ssh_host_key" > /dev/null
    dropbear -s -w -p "${NVIL_SSH_PORT:-2222}" -r "$ssh_host_key"
fi

# Check if no arguments are passed to the script
if [ "$#" -eq 0 ]; then
    # Check if the sleep process is running
    pidof sleep > /dev/null || {
        # If sleep is not running, start it in interactive mode without creating a new process group
        exec sleep infinity
    }
fi

# Default to run whatever the user wanted, e.g. "sh"
exec "$@"
