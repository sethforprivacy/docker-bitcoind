# Use a pinned Debian release image as build stage (kept current by Renovate).
# The codename is pinned rather than tracking debian:stable-slim so that the
# next Debian major release arrives as an explicit, human-reviewed PR instead
# of an automerged digest update.
FROM debian:trixie-slim@sha256:8aa5a7bf5a1955bddbe7d74fcdd0b91ab30e74362a8b73af672b0481b35b44a0 AS builder

# Install the download/verification tooling. This stage is ephemeral, so no
# package upgrades: the base digest is pinned and kept current by Renovate.
RUN DEBIAN_FRONTEND=noninteractive apt-get update \
    && DEBIAN_FRONTEND=noninteractive apt-get install -y --no-install-recommends \
        ca-certificates \
        wget \
        gnupg \
    && apt clean && rm -rf /var/lib/apt/lists/* /tmp/* /var/tmp/*

# Set variables necessary for download and verification of bitcoind
ARG TARGETARCH
ARG ARCH
# renovate: datasource=github-releases depName=bitcoin/bitcoin versioning=loose extractVersion=^v(?<version>.+)$
ARG VERSION=32.1
# Primary key fingerprints of the Bitcoin Core release builders whose
# signatures on the release SHA256SUMS are accepted. The corresponding public
# keys are vendored under builder-keys/ (see builder-keys/README.md) and are
# pinned by these fingerprints, so verification depends on no keyserver being
# available, honest, or current.
ARG BITCOIN_CORE_SIGNATURES="0AD83877C1F0CD1EE9BD660AD7CC770B81FD22A8 \
    152812300785C96444D3334D17565732E08E5E41 \
    71A3B16735405025D447E8F274810B012346C9A6 \
    A8FC55F3B04BA3146F3492E79303B33A305224CB \
    D1DBF2C4B96F2DEBF4C16654410108112E7EA81F \
    E61773CD6E01040E2F1BD78CE7E2984B6289C93A \
    E777299FC265DD04793070EB944D35F9AC3DB76A \
    ED9BDF7AD6A55E232E84524257FF9BDBCC301009 \
    F4FC70F07310028424EFC20A8E4256593F177720 \
    67AA5B46E7AF78053167FE343B8F814A784218F8 \
    "
# Minimum number of distinct pinned builders whose valid signatures the
# release SHA256SUMS must carry. Bitcoin Core releases are independently
# reproduced by many builders; the previous 1-of-3 check accepted a release
# attested by a single builder, weaker than the reproducible-builds trust
# model the signatures exist to provide.
ARG MIN_SIGNATURES=3

# Don't use base image's bitcoin package for a few reasons:
# 1. Would need to use ppa/latest repo for the latest release.
# 2. Some package generates /etc/bitcoin.conf on install and that's dangerous to bake in with Docker Hub.
# 3. Verifying pkg signature from main website should inspire confidence and reduce chance of surprises.
# Instead fetch, verify, and extract to Docker image
COPY builder-keys/*.asc /builder-keys/
RUN case ${TARGETARCH:-amd64} in \
    "arm64") ARCH="aarch64";; \
    "amd64") ARCH="x86_64";; \
    *) echo "Dockerfile does not support this platform"; exit 1 ;; \
    esac \
    && gpg --import /builder-keys/*.asc \
    # Assert every vendored key file carries a pinned primary fingerprint, so
    # a substituted or accidentally added key file cannot vouch for a release
    && for f in /builder-keys/*.asc; do \
        fpr="$(gpg --show-keys --with-colons "$f" | awk -F: '/^fpr/ {print $10; exit}')"; \
        case " ${BITCOIN_CORE_SIGNATURES} " in \
            *" ${fpr} "*) ;; \
            *) echo "Unpinned builder key file: $f"; exit 1 ;; \
        esac; \
    done \
    && printf '%s\n' ${BITCOIN_CORE_SIGNATURES} | grep -v '^$' > /pinned-fprs \
    && wget -q https://bitcoincore.org/bin/bitcoin-core-${VERSION}/SHA256SUMS.asc \
            https://bitcoincore.org/bin/bitcoin-core-${VERSION}/SHA256SUMS \
            https://bitcoincore.org/bin/bitcoin-core-${VERSION}/bitcoin-${VERSION}-${ARCH}-linux-gnu.tar.gz \
    # Count distinct pinned builders with a good signature on SHA256SUMS.
    # gpg exits nonzero when any signature cannot be checked (e.g. one from
    # a builder whose key was deliberately not vendored), so the exit code
    # is ignored and the counted, fingerprint-matched signatures decide.
    # VALIDSIG alone is not enough: gpg also emits it for signatures from
    # revoked or expired keys (paired with REVKEYSIG/EXPKEYSIG), so a
    # fingerprint only counts when its VALIDSIG is paired with a GOODSIG.
    && good_sigs="$(gpg --status-fd 1 --verify SHA256SUMS.asc SHA256SUMS 2>/dev/null \
        | awk '/^\[GNUPG:\] (GOODSIG|EXPSIG|EXPKEYSIG|REVKEYSIG|BADSIG|ERRSIG) /{p=($2=="GOODSIG")} /^\[GNUPG:\] VALIDSIG /{if(p)print $NF;p=0}' \
        | sort -u \
        | grep -cFxf /pinned-fprs || true)" \
    && echo "SHA256SUMS carries ${good_sigs} good signatures from pinned builders (need ${MIN_SIGNATURES})" \
    && test "${good_sigs}" -ge "${MIN_SIGNATURES}" \
    && sha256sum --ignore-missing --check SHA256SUMS \
    && tar -xzvf bitcoin-${VERSION}-${ARCH}-linux-gnu.tar.gz -C /opt \
    && ln -sv bitcoin-${VERSION} /opt/bitcoin \
    && /opt/bitcoin/libexec/test_bitcoin --show_progress \
    && rm -v /opt/bitcoin/libexec/test_bitcoin /opt/bitcoin/bin/bitcoin-qt

# Use the same pinned Debian release image as base for the main image (kept
# current by Renovate; codename pinned, see builder stage). No packages are
# installed: gosu is replaced by setpriv, which ships in the Debian base
# (util-linux).
# The upgrade layer exists to unblock the Trivy gate when the pinned base
# digest lags a published Debian security fix (Debian rebuilds its slim
# images on its own schedule, which can lag by days; measured: the current
# digest still ships an unfixed libzstd1 HIGH that this layer patches).
# Note it does not provide timely patching on its own: the publish workflow
# has no schedule and caches layers, so the layer only re-runs when the
# Dockerfile or the base digest changes.
FROM debian:trixie-slim@sha256:8aa5a7bf5a1955bddbe7d74fcdd0b91ab30e74362a8b73af672b0481b35b44a0 AS final
LABEL author="Kyle Manna <kyle@kylemanna.com>" \
      maintainer="Seth For Privacy <seth@sethforprivacy.com>"

WORKDIR /bitcoin

# Upgrade all packages in the pinned base (a few MB on a fresh digest)
RUN apt-get update \
    && apt-get upgrade -y \
    && apt clean && rm -rf /var/lib/apt/lists/* /tmp/* /var/tmp/*

# Set bitcoin user and group with static IDs
ARG GROUP_ID=1000
ARG USER_ID=1000
RUN groupadd -g ${GROUP_ID} bitcoin \
    && useradd -u ${USER_ID} -g bitcoin -d /bitcoin -s /usr/sbin/nologin bitcoin

# Copy over bitcoind binaries
COPY --chown=bitcoin:bitcoin --from=builder /opt/bitcoin/bin/ /usr/local/bin/

# Copy scripts to Docker image
COPY ./bin ./docker-entrypoint.sh /usr/local/bin/

# Enable entrypoint script
ENTRYPOINT ["docker-entrypoint.sh"]

# Set HOME
ENV HOME=/bitcoin

# Expose default p2p and RPC ports
EXPOSE 8332 8333

# Expose default bitcoind storage location
VOLUME ["/bitcoin/.bitcoin"]
# Add HEALTHCHECK probing the local RPC (credentials come from bitcoin.conf,
# which bitcoin-cli reads from $HOME/.bitcoin by default)
HEALTHCHECK --interval=30s --timeout=10s --start-period=60s --retries=3 CMD bitcoin-cli -rpcconnect=127.0.0.1 -rpcport=8332 getblockchaininfo > /dev/null 2>&1 || exit 1

CMD ["btc_oneshot"]
