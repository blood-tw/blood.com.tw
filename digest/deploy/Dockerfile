FROM ubuntu:26.04

RUN apt-get update \
    && DEBIAN_FRONTEND=noninteractive apt-get install -y --no-install-recommends \
       clang git gh curl ca-certificates util-linux \
    && rm -rf /var/lib/apt/lists/* \
    && useradd --create-home --uid 10001 --user-group digest \
    && install -d -m 700 -o digest -g digest /work /home/digest/.config/blood-digest

USER digest
ENV HOME=/home/digest PATH=/home/digest/.blood/bin:$PATH
WORKDIR /home/digest
ARG BLOOD_VERSION=0.0.30
RUN curl -fsSL --proto '=https' --proto-redir '=https' \
      "https://raw.githubusercontent.com/anomalyco/blood/v${BLOOD_VERSION}/tools/install/install.sh" -o install.sh \
    && echo 'aa370ee4ec5204e7c76273840e27af55ca55a72f8171f29de323aae0ad6a2a6e  install.sh' | sha256sum -c - \
    && sh install.sh --version "$BLOOD_VERSION" \
    && rm install.sh \
    && blood --version

ENV XDG_CACHE_HOME=/work/cache GIT_TERMINAL_PROMPT=0 GH_PROMPT_DISABLED=1 GH_NO_UPDATE_NOTIFIER=1
COPY --chmod=755 entrypoint.sh /usr/local/bin/digest-entrypoint
WORKDIR /work
ENTRYPOINT ["/usr/local/bin/digest-entrypoint"]
