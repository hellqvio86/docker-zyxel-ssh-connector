# Builder stage: creates a self-contained virtualenv with the app and dependencies
FROM python:3.15-slim@sha256:08a4c22c92b79ec821a7ad49768480039ee5b7accac3955228e75366e30abc8e AS builder

ENV DEBIAN_FRONTEND=noninteractive

RUN apt-get update && \
    apt-get upgrade -y && \
    apt-get install -y --no-install-recommends \
    build-essential \
    gcc \
    libssl-dev \
    libffi-dev \
    curl \
    ca-certificates && \
    apt-get clean && rm -rf /var/lib/apt/lists/*

WORKDIR /src

# Copy project metadata and source
COPY pyproject.toml uv.lock ./
COPY src ./src

# Install uv, create uv-managed venv directly in /opt/venv and install the package into it
RUN curl -LsSf https://astral.sh/uv/install.sh | sh && \
    export PATH="/root/.local/bin:$PATH" && \
    uv venv /opt/venv && \
    uv pip install --python /opt/venv/bin/python .

# Final runtime image: minimal image containing only runtime deps and the venv copied from builder
FROM python:3.15-slim@sha256:08a4c22c92b79ec821a7ad49768480039ee5b7accac3955228e75366e30abc8e AS runtime

ENV DEBIAN_FRONTEND=noninteractive

# Install SSH client and certificates (needed to connect to switches)
RUN apt-get update && \
    apt-get upgrade -y && \
    apt-get install -y --no-install-recommends openssh-client ca-certificates && \
    rm -rf /usr/local/lib/python*/site-packages/pip* /root/.cache && \
    apt-get clean && rm -rf /var/lib/apt/lists/*

# Copy the pre-built virtualenv from the builder stage
COPY --from=builder /opt/venv /opt/venv

ENV PATH="/opt/venv/bin:${PATH}"

ARG VERSION=latest
LABEL version=$VERSION

WORKDIR /app

# Expose nothing by default; entrypoint is the CLI
ENTRYPOINT ["zyxel-cli"]
