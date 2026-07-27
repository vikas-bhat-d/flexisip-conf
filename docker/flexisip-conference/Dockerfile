# ==============================================================================
# DOCKERFILE FOR STANDALONE FLEXISIP CONFERENCE SERVER (SFU)
# ==============================================================================
# In Flexisip 2.6+, the conference server (SFU) is compiled as part of the core suite.
# This Dockerfile references the built Linphone Flexisip image to avoid recompiling C++.
FROM linphone-flexisip-server:2.6

LABEL maintainer="Vikas Bhat D & Antigravity"
LABEL description="Linphone Standalone Flexisip Conference Server (SFU)"

# Expose internal conference server port
EXPOSE 5062/udp 5062/tcp

HEALTHCHECK --interval=30s --timeout=10s --start-period=15s --retries=3 \
    CMD pgrep flexisip || exit 1

# Launch flexisip with the standalone conference configuration
ENTRYPOINT ["flexisip"]
CMD ["--config", "/etc/flexisip/conference.conf"]
