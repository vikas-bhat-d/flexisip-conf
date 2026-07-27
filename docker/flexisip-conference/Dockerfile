# ==============================================================================
# DOCKERFILE FOR STANDALONE FLEXISIP CONFERENCE SERVER
# ==============================================================================
FROM debian:bookworm-slim

LABEL maintainer="Vikas Bhat D & Antigravity"
LABEL description="Linphone Standalone Flexisip Conference Server (SFU)"

ENV DEBIAN_FRONTEND=noninteractive

# Install dependencies and tools
RUN apt-get update && apt-get install -y --no-install-recommends \
    curl \
    gnupg2 \
    ca-certificates \
    apt-transport-https \
    lsb-release \
    redis-tools \
    procps \
    && rm -rf /var/lib/apt/lists/*

# Add Belledonne Communications repository
RUN curl -fsSL https://linphone.org/snapshots/debian/repo.gpg.key | gpg --dearmor -o /usr/share/keyrings/belledonne-archive-keyring.gpg \
    && echo "deb [arch=amd64 signed-by=/usr/share/keyrings/belledonne-archive-keyring.gpg] https://linphone.org/snapshots/debian bookworm main" > /etc/apt/sources.list.d/belledonne.list

# Install flexisip and standalone conference server package
# In Flexisip 2.6+, flexisip-conference is decoupled from the main process
RUN apt-get update && apt-get install -y --allow-unauthenticated --no-install-recommends \
    flexisip \
    && rm -rf /var/lib/apt/lists/*

# Create directory for conference config and logs
RUN mkdir -p /etc/flexisip /var/log/flexisip

# Expose internal conference server port
EXPOSE 5062/udp 5062/tcp

HEALTHCHECK --interval=30s --timeout=10s --start-period=15s --retries=3 \
    CMD pgrep flexisip || exit 1

# Launch flexisip with the conference configuration
ENTRYPOINT ["flexisip"]
CMD ["--config", "/etc/flexisip/conference.conf"]
