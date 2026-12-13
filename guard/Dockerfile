# SysPet guard image: Ubuntu (like the lab machines) with bash and the tools the script needs.
FROM ubuntu:24.04
RUN apt-get update && apt-get install -y --no-install-recommends procps gawk iproute2 \
    && rm -rf /var/lib/apt/lists/*
# Run as a normal user, never as root. Ubuntu 24.04 already has user "ubuntu" (uid 1000).
# /data belongs to it so the shared volume is created writable for it.
RUN mkdir /data && chown ubuntu:ubuntu /data
COPY guard.sh /app/guard.sh
USER ubuntu
CMD ["bash", "/app/guard.sh"]
