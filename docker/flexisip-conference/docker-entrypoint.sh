#!/bin/sh
# ==============================================================================
# Docker Entrypoint for Flexisip Conference Server
# Substitutes environment variables into the config file before starting
# ==============================================================================
set -e

CONF_TEMPLATE="/etc/opt/belledonne-communications/flexisip-conference/flexisip-conference.conf.template"
CONF_OUTPUT="/etc/opt/belledonne-communications/flexisip-conference/flexisip-conference.conf"

# Ensure the config directory is writable (copy from read-only mount)
mkdir -p "$(dirname "$CONF_OUTPUT")"

echo "==> Substituting environment variables into conference config..."
envsubst < "$CONF_TEMPLATE" > "$CONF_OUTPUT"

echo "==> Generated config:"
cat "$CONF_OUTPUT"

echo "==> Starting flexisip-conference..."
exec /opt/belledonne-communications/flexisip-conference/bin/flexisip-conference \
    --config "$CONF_OUTPUT" \
    "$@"
