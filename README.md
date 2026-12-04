# Bitcoind for Docker

Docker image that runs the Bitcoin Core `bitcoind` node in a container for easy deployment.

* Image: [`ghcr.io/sethforprivacy/bitcoind`](https://github.com/sethforprivacy/docker-bitcoind/pkgs/container/bitcoind)
* Tags: `latest`, the Bitcoin Core version (e.g. `32.1`), and the build's git SHA — all pointing at the same signed, multi-arch (amd64/arm64) manifest.

***Note: Credit for the original image goes to https://github.com/kylemanna/docker-bitcoind — this fork hardens the trust model and keeps itself current.***

## Requirements

* Any Docker-capable host (Linux VMs or bare metal recommended)
* Roughly 1 TB of disk for a full mainnet node (and always growing)
* At least 2 GB RAM

## Quick start

1. Create a volume to persist the blockchain data, then start the node:

        docker volume create bitcoind-data
        docker run -d --name bitcoind-node \
            -v bitcoind-data:/bitcoin/.bitcoin \
            -p 8333:8333 \
            -p 127.0.0.1:8332:8332 \
            ghcr.io/sethforprivacy/bitcoind:latest

   The RPC port is published to localhost only — adjust if your RPC client runs on another machine, and never expose `8332` to untrusted networks.

2. Watch it sync:

        docker logs -f bitcoind-node

3. Query it over RPC (credentials were generated on first start, see [docs/config.md](docs/config.md)):

        docker exec bitcoind-node bitcoin-cli getblockchaininfo

Or with Docker Compose:

```yaml
services:
  bitcoind:
    image: ghcr.io/sethforprivacy/bitcoind:latest
    restart: unless-stopped
    ports:
      - "8333:8333"
      - "127.0.0.1:8332:8332"
    volumes:
      - bitcoind-data:/bitcoin/.bitcoin

volumes:
  bitcoind-data:
```

## Configuration

On first start a minimal `bitcoin.conf` is generated with a **random RPC password**. Behavior can be tuned with environment variables (`REGTEST`, `DISABLEWALLET`, `PRINTTOCONSOLE`, `RPCUSER`, `RPCPASSWORD`) or by mounting your own `bitcoin.conf` — see [docs/config.md](docs/config.md).

The container runs `bitcoind` as an unprivileged `bitcoin` user (uid/gid 1000). To run under different ids at runtime use `docker run --user`, or bake different ids into the image at build time with the `USER_ID`/`GROUP_ID` build args — see [docs/build.md](docs/build.md).

Optional systemd unit in the [`init`](init) directory.

## Trust model

* The `bitcoind` binaries are the official [Bitcoin Core](https://bitcoincore.org) release binaries, downloaded over HTTPS and accepted only if the release `SHA256SUMS` carries valid signatures from at least **3 of 10 pinned release builders** (keys vendored in [`builder-keys/`](builder-keys), pinned by fingerprint — no keyserver involved). See [builder-keys/README.md](builder-keys/README.md).
* The base image is digest-pinned to a Debian release codename (`debian:trixie-slim`, kept current by Renovate) and the release fails CI if Trivy finds any fixable HIGH/CRITICAL vulnerability in it.
* Images published to GHCR are signed at publish time with keyless Sigstore signatures (Fulcio certificate + Rekor log entry, issued via GitHub Actions OIDC).

### Verifying the image

With [cosign](https://github.com/sigstore/cosign) installed:

    cosign verify ghcr.io/sethforprivacy/bitcoind:latest \
      --certificate-identity 'https://github.com/sethforprivacy/docker-bitcoind/.github/workflows/update-image-on-push.yml@refs/heads/master' \
      --certificate-oidc-issuer https://token.actions.githubusercontent.com

The identity is pinned to this repository's publish workflow on `master`, so only images published from reviewed, merged code verify. All tags of a release (`latest`, the Bitcoin version, and the git SHA) point at the same signed digest, and the signature is recursive: it covers the multi-arch index and each architecture's image manifest.

## Documentation

* [docs/build.md](docs/build.md) — building the image (including custom uid/gid and the signature threshold)
* [docs/config.md](docs/config.md) — configuration via environment variables or a custom `bitcoin.conf`
* [docs/debug.md](docs/debug.md) — logs, health checks, and debugging

## Contributing

See [CONTRIBUTING.md](CONTRIBUTING.md).
