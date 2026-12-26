# Connect IQ toolchain: JDK + lindell/connect-iq-sdk-manager-cli.
# The SDK itself and device files are downloaded at runtime into the
# ciq-sdk volume (requires a one-time Garmin login inside the container).
FROM eclipse-temurin:21-jdk-noble

ARG CIQ_CLI_VERSION=0.8.4
ARG TARGETARCH

RUN apt-get update \
 && apt-get install -y --no-install-recommends ca-certificates curl unzip openssl librsvg2-bin \
 && rm -rf /var/lib/apt/lists/*

RUN set -eux; \
    case "$TARGETARCH" in \
      arm64) arch=Linux_ARM64 ;; \
      amd64) arch=Linux_x86_64 ;; \
      *) echo "unsupported arch $TARGETARCH" >&2; exit 1 ;; \
    esac; \
    f="connect-iq-sdk-manager-cli_${CIQ_CLI_VERSION}_${arch}.tar.gz"; \
    base="https://github.com/lindell/connect-iq-sdk-manager-cli/releases/download/v${CIQ_CLI_VERSION}"; \
    cd /tmp; \
    curl -fsSLO "$base/$f"; \
    curl -fsSL "$base/checksums.txt" | grep " $f\$" | sha256sum -c -; \
    tar -xzf "$f" -C /usr/local/bin connect-iq-sdk-manager; \
    rm "$f"

COPY docker/entrypoint.sh /usr/local/bin/entrypoint.sh
RUN chmod +x /usr/local/bin/entrypoint.sh

WORKDIR /work
ENTRYPOINT ["/usr/local/bin/entrypoint.sh"]
CMD ["bash"]
