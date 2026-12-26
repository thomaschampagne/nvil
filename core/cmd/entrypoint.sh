#!/bin/bash

# Start SSH server (dropbear) on an unprivileged port, host key persisted in $HOME
# Disable with NVIL_SSH_ENABLED=false
if [ "${NVIL_SSH_ENABLED:-true}" = "true" ] && command -v dropbear > /dev/null; then
    ssh_dir="$HOME/.ssh"
    ssh_host_key="$ssh_dir/dropbear_ed25519_host_key"
    mkdir -p "$ssh_dir" 2> /dev/null || echo "dropbear: cannot create $ssh_dir" >&2
    # The runtime may have created $ssh_dir as root when mounting
    # authorized_keys into it (see compose volumes), before this
    # non-root entrypoint runs. Repair ownership first, otherwise
    # chmod and host-key generation fail and dropbear never starts.
    # authorized_keys itself is a read-only bind mount: chown the
    # directory only, never recurse into it.
    if [ "$(stat -c %U "$ssh_dir" 2> /dev/null)" != "$(id -un)" ]; then
        sudo -n chown "$(id -un):$(id -gn)" "$ssh_dir" 2> /dev/null \
            || echo "dropbear: $ssh_dir is not owned by $(id -un); cannot start SSH server" >&2
    fi
    chmod 700 "$ssh_dir" 2> /dev/null || true
    if [ -e "$ssh_host_key" ] && [ "$(stat -c %U "$ssh_host_key" 2> /dev/null)" != "$(id -un)" ]; then
        sudo -n chown "$(id -un):$(id -gn)" "$ssh_host_key" 2> /dev/null || true
    fi
    if [ ! -r "$ssh_host_key" ]; then
        dropbearkey -t ed25519 -f "$ssh_host_key" > /dev/null \
            || echo "dropbear: cannot generate host key at $ssh_host_key" >&2
    fi
    if [ -r "$ssh_host_key" ]; then
        dropbear -E -s -w -p "${NVIL_SSH_PORT:-2222}" -r "$ssh_host_key" \
            || echo "dropbear: failed to start on port ${NVIL_SSH_PORT:-2222}" >&2
    fi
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
