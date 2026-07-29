ARG PYTHON_BASE_IMAGE=python:3.12-slim
FROM ${PYTHON_BASE_IMAGE}

ENV PYTHONDONTWRITEBYTECODE=1 \
    PYTHONUNBUFFERED=1 \
    PIP_NO_CACHE_DIR=1

RUN sed -i 's|http://deb.debian.org/debian|http://mirrors.aliyun.com/debian|g' /etc/apt/sources.list.d/debian.sources \
    && apt-get update \
    && apt-get install -y --no-install-recommends ca-certificates git curl nodejs npm ripgrep zsh \
    && rm -rf /var/lib/apt/lists/*

RUN python -m pip install --upgrade pip \
    -i https://mirrors.aliyun.com/pypi/simple/ \
    --trusted-host mirrors.aliyun.com \
    && python -m pip install uv openai-codex pyodps pytest chromadb \
    -i https://mirrors.aliyun.com/pypi/simple/ \
    --trusted-host mirrors.aliyun.com

ARG CODEX_CLI_VERSION=latest
ARG CODEX_NPM_REGISTRY=https://registry.npmjs.org

RUN npm config set registry "${CODEX_NPM_REGISTRY}" \
    && npm install -g --no-audit --no-fund "@openai/codex@${CODEX_CLI_VERSION}" \
    && command -v codex \
    && codex --version

WORKDIR /workspace/repo

CMD ["codex", "--version"]
