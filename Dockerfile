FROM ubuntu:noble

SHELL ["/bin/bash", "-o", "pipefail", "-c"]

# ================================
# apt
# ================================
# hadolint ignore=DL3008
RUN export DEBIAN_FRONTEND=noninteractive DEBCONF_NONINTERACTIVE_SEEN=true && \
    apt-get update && \
    apt-get install -y --no-install-recommends \
    ca-certificates \
    curl \
    sudo \
    build-essential \
    make \
    locales \
    unzip \
    git \
    ripgrep \
    libncurses6 \
    libncurses-dev \
    binutils \
    gnupg2 \
    libc6-dev \
    libcurl4-openssl-dev \
    libedit2 \
    libgcc-13-dev \
    libpython3-dev \
    libsqlite3-0 \
    libstdc++-13-dev \
    libxml2-dev \
    libz3-dev \
    lsof \
    pkg-config \
    tzdata \
    zlib1g-dev \
    openssl \
    libssl-dev \
    inotify-tools \
    jq \
    uidmap \
    kmod \
    iptables \
    docker.io \
    docker-compose-v2 \
    socat \
    screen \
    docker-buildx \
    openssh-client && \
    rm -rf /var/lib/apt/lists/*

# ================================
# GitHub gh
# ================================
# hadolint ignore=DL3008
RUN install -d /etc/apt/keyrings && \
    chmod 755 /etc/apt/keyrings && \
    curl -fsSL https://cli.github.com/packages/githubcli-archive-keyring.gpg \
      -o /etc/apt/keyrings/githubcli-archive-keyring.gpg && \
    chmod go+r /etc/apt/keyrings/githubcli-archive-keyring.gpg && \
    echo "deb [arch=$(dpkg --print-architecture) signed-by=/etc/apt/keyrings/githubcli-archive-keyring.gpg] https://cli.github.com/packages stable main" \
      > /etc/apt/sources.list.d/github-cli.list && \
    apt-get update && \
    apt-get install -y --no-install-recommends gh && \
    rm -rf /var/lib/apt/lists/*

# ================================
# User
# ================================
RUN useradd --user-group --create-home --home-dir /home/dev --shell /bin/bash dev && \
    echo "dev ALL=(ALL) NOPASSWD:ALL" > /etc/sudoers.d/dev && \
    chmod 0440 /etc/sudoers.d/dev && \
    usermod -aG docker dev

# ================================
# Docker
# ================================
ENV DOCKER_HOST="unix:///var/run/docker.sock"

USER dev:dev
WORKDIR /home/dev

# ================================
# Swift
# ================================
WORKDIR /tmp/swiftly
RUN NONINTERACTIVE=1 curl -fsSLO "https://download.swift.org/swiftly/linux/swiftly-$(uname -m).tar.gz" && \
    tar zxf "swiftly-$(uname -m).tar.gz" && \
    ./swiftly init --quiet-shell-followup && \
    . "${SWIFTLY_HOME_DIR:-$HOME/.local/share/swiftly}/env.sh" && \
    hash -r && \
    echo "source /home/dev/.local/share/swiftly/env.sh" >> /home/dev/.bashrc && \
    rm -f "swiftly-$(uname -m).tar.gz"

# ================================
# Homebrew / tools
# ================================
RUN NONINTERACTIVE=1 /bin/bash -c "$(curl -fsSL https://raw.githubusercontent.com/Homebrew/install/HEAD/install.sh)" && \
    { \
      echo; \
      echo "eval \"\$(/home/linuxbrew/.linuxbrew/bin/brew shellenv)\""; \
    } >> /home/dev/.bashrc

ENV PATH="/home/linuxbrew/.linuxbrew/bin:/home/linuxbrew/.linuxbrew/sbin:${PATH}"

RUN brew tap oven-sh/bun && \
    brew install \
      act \
      awscli \
      bun \
      deno \
      gemini-cli \
      gitmoji \
      hadolint \
      neovim \
      node \
      shellcheck \
      shfmt \
      swift-format \
      swift-protobuf \
      tree \
      uv \
      xh && \
    brew cleanup -s && \
    rm -rf "$(brew --cache)" && \
    bun install -g @openai/codex@latest && \
    uv python install 3.14 && \
    python3 -m pip install --user --break-system-packages --no-cache-dir pyyaml==6.0.3

# ================================
# PATH / Alias
# ================================
RUN echo "export PATH=\"\$HOME/.local/bin:\$PATH\"" >> /home/dev/.bashrc && \
    echo "export PATH=\"\$HOME/.bun/bin:\$PATH\"" >> /home/dev/.bashrc && \
    echo 'alias codex-force="codex --yolo"' >> /home/dev/.bashrc && \
    echo 'alias vi="nvim"' >> /home/dev/.bashrc

WORKDIR /workspace
CMD ["/bin/bash"]

