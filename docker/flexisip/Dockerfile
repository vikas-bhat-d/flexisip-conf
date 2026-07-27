# ==============================================================================
# OFFICIAL LINPHONE FLEXISIP SERVER DOCKERFILE (Ubuntu 22.04 LTS Jammy)
# Includes Proxy, Presence, and Conference Server suites (bc-flexisip)
# ==============================================================================
FROM ubuntu:22.04

# Prevent interactive prompts during package installation
ENV DEBIAN_FRONTEND=noninteractive

# 1. Install prerequisites and Belledonne Communications official APT repository
RUN apt-get update -qq && \
    apt-get install -y --no-install-recommends \
        ca-certificates \
        gnupg \
        wget \
        curl \
        libmariadb3 && \
    wget -qO- https://download.linphone.org/snapshots/ubuntu/pubkey.gpg | gpg --dearmor -o /usr/share/keyrings/belledonne-archive-keyring.gpg && \
    echo 'deb [signed-by=/usr/share/keyrings/belledonne-archive-keyring.gpg arch=amd64] https://download.linphone.org/snapshots/ubuntu jammy stable' > /etc/apt/sources.list.d/belledonne.list && \
    apt-get update -qq && \
    apt-get install -y --no-install-recommends \
        bc-flexisip && \
    apt-get clean && \
    rm -rf /var/lib/apt/lists/*

# Add flexisip binary to system PATH
ENV PATH="${PATH}:/opt/belledonne-communications/bin"

# Create directories for logs and runtime pid files
RUN mkdir -p /var/log/flexisip /var/run/flexisip && \
    chown -R root:root /var/log/flexisip /var/run/flexisip

# Expose SIP UDP/TCP and SIPS TLS ports, plus standalone conference port
EXPOSE 5060/udp 5060/tcp 5061/tcp 5062/udp 5062/tcp

# Default entrypoint runs flexisip
ENTRYPOINT ["flexisip"]
CMD ["--server", "proxy", "--configfile", "/etc/flexisip/flexisip.conf"]
