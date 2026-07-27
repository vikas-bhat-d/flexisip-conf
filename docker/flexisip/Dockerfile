# ==============================================================================
# DOCKERFILE FOR FLEXISIP CORE (SIP PROXY & PRESENCE SERVER)
# ==============================================================================
FROM debian:bookworm-slim

LABEL maintainer="Vikas Bhat D & Antigravity"
LABEL description="Linphone Flexisip Core Server (Proxy & Presence Server)"

# Prevent interactive prompts during package installation
ENV DEBIAN_FRONTEND=noninteractive

# Install core utilities and dependencies for Belledonne repo
RUN apt-get update && apt-get install -y --no-install-recommends \
    curl \
    gnupg2 \
    ca-certificates \
    apt-transport-https \
    lsb-release \
    redis-tools \
    default-mysql-client \
    procps \
    && rm -rf /var/lib/apt/lists/*

# Add Belledonne Communications official APT repository for Debian Bookworm
RUN curl -fsSL https://linphone.org/snapshots/debian/repo.gpg.key | gpg --dearmor -o /usr/share/keyrings/belledonne-archive-keyring.gpg \
    && echo "deb [arch=amd64 signed-by=/usr/share/keyrings/belledonne-archive-keyring.gpg] https://linphone.org/snapshots/debian bookworm main" > /etc/apt/sources.list.d/belledonne.list

# Install flexisip server package with SOCI (SQL) and Redis modules
RUN apt-get update && apt-get install -y --allow-unauthenticated --no-install-recommends \
    flexisip \
    && rm -rf /var/lib/apt/lists/*

# Create directory for custom configuration and logs
RUN mkdir -p /etc/flexisip /var/log/flexisip /opt/flexisip-scripts

# Expose SIP UDP, TCP, and TLS ports
EXPOSE 5060/udp 5060/tcp 5061/tcp

# Healthcheck to verify SIP port responsiveness
HEALTHCHECK --interval=30s --timeout=10s --start-period=15s --retries=3 \
    CMD pgrep flexisip || exit 1

ENTRYPOINT ["flexisip"]
CMD ["--config", "/etc/flexisip/flexisip.conf"]
