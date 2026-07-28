# ==============================================================================
# DOCKERFILE FOR STANDALONE FLEXISIP CONFERENCE SERVER
# Package: bc-flexisip-conference (SEPARATE from bc-flexisip proxy)
# Binary:  /opt/belledonne-communications/flexisip-conference/bin/flexisip-conference
# Supported OS: Ubuntu 24.04 LTS (Noble) — as per official Linphone docs
# Ref: https://wiki.linphone.org/xwiki/wiki/public/view/Flexisip/Conference%20server/Installation/
# ==============================================================================
FROM ubuntu:24.04

LABEL maintainer="Vikas Bhat D"
LABEL description="Linphone Standalone Flexisip Conference Server (bc-flexisip-conference)"

ENV DEBIAN_FRONTEND=noninteractive

# Install prerequisites, add Belledonne APT repo for Ubuntu 24 (Noble), install bc-flexisip-conference
RUN apt-get update -qq && \
    apt-get install -y --no-install-recommends \
        ca-certificates \
        gnupg \
        wget \
        gettext-base \
        libmariadb3 && \
    wget -qO- https://download.linphone.org/snapshots/ubuntu/keyring.gpg | \
        gpg --dearmor -o /usr/share/keyrings/belledonne-archive-keyring.gpg && \
    printf 'Types: deb\nURIs: https://download.linphone.org/snapshots/ubuntu/\nSuites: noble\nArchitectures: amd64\nComponents: stable\nSigned-By: /usr/share/keyrings/belledonne-archive-keyring.gpg\n' \
        > /etc/apt/sources.list.d/belledonne.sources && \
    apt-get update -qq && \
    apt-get install -y --no-install-recommends \
        bc-flexisip-conference && \
    apt-get clean && \
    rm -rf /var/lib/apt/lists/*

# Add conference binary to PATH
ENV PATH="${PATH}:/opt/belledonne-communications/flexisip-conference/bin"

# Create runtime directories
RUN mkdir -p /var/log/flexisip-conference \
             /var/run/flexisip-conference \
             /var/opt/belledonne-communications/flexisip-conference/log \
             /etc/opt/belledonne-communications/flexisip-conference && \
    chown -R root:root \
        /var/log/flexisip-conference \
        /var/run/flexisip-conference \
        /var/opt/belledonne-communications/flexisip-conference \
        /etc/opt/belledonne-communications/flexisip-conference

# Copy the entrypoint script
COPY docker-entrypoint.sh /usr/local/bin/docker-entrypoint.sh
RUN chmod +x /usr/local/bin/docker-entrypoint.sh

# The conference server communicates only with the proxy on port 6064 (internal)
EXPOSE 6064/tcp

HEALTHCHECK --interval=30s --timeout=10s --start-period=30s --retries=3 \
    CMD pgrep -f flexisip-conference || exit 1

ENTRYPOINT ["/usr/local/bin/docker-entrypoint.sh"]
