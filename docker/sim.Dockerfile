# Connect IQ simulator for unit tests and screenshots. The SDK's simulator is a
# Linux x86_64 binary, so this image is linux/amd64 (Rosetta on Apple silicon).
# The SDK itself comes from the ~/.Garmin bind mount.
FROM eclipse-temurin:21-jdk-noble

RUN apt-get update \
 && apt-get install -y --no-install-recommends \
      xvfb xauth imagemagick xdotool \
      libgtk-3-0t64 libwebkit2gtk-4.1-0 libsoup-3.0-0 libsecret-1-0 \
      libusb-1.0-0 libjpeg-turbo8 libsm6 libxxf86vm1 \
 && rm -rf /var/lib/apt/lists/*

WORKDIR /work
CMD ["bash"]
