# Bitcoind for Docker

Docker image that runs the Bitcoin bitcoind node in a container for easy deployment.

***Note: Credit for this image goes almost entirely to https://github.com/kylemanna/docker-bitcoind, I have added some optimizations and wanted a way to keep more easily up to date.***

## Requirements

* Physical machine, cloud instance, or VPS that supports Docker (i.e. [Vultr](http://bit.ly/1HngXg0), [Digital Ocean](http://bit.ly/18AykdD), KVM or XEN based VMs) running Ubuntu 14.04 or later (*not OpenVZ containers!*)
* At least 500 GB to store the block chain files (and always growing!)
* At least 1 GB RAM + 2 GB swap file

Recommended and tested on unadvertised (only shown within control panel) [Vultr SATA Storage 1024 MB RAM/250 GB disk instance @ $10/mo](http://bit.ly/vultrbitcoind).  Vultr also *accepts Bitcoin payments*!

## Quick Start

1. Create a `bitcoind-data` volume to persist the bitcoind blockchain data, should exit immediately.  The `bitcoind-data` container will store the blockchain when the node container is recreated (software upgrade, reboot, etc):

        docker volume create --name=bitcoind-data
        docker run -v bitcoind-data:/bitcoin/.bitcoin --name=bitcoind-node -d \
            -p 8333:8333 \
            -p 127.0.0.1:8332:8332 \
            ghcr.io/sethforprivacy/bitcoind:latest

2. Verify that the container is running and bitcoind node is downloading the blockchain

        $ docker ps
        CONTAINER ID        IMAGE                         COMMAND             CREATED             STATUS              PORTS                                              NAMES
        d0e1076b2dca        ghcr.io/sethforprivacy/bitcoind:latest     "btc_oneshot"       2 seconds ago       Up 1 seconds        127.0.0.1:8332->8332/tcp, 0.0.0.0:8333->8333/tcp   bitcoind-node

3. You can then access the daemon's output thanks to the [docker logs command]( https://docs.docker.com/reference/commandline/cli/#logs)

        docker logs -f bitcoind-node

4. Install optional init scripts for upstart and systemd are in the `init` directory.

## Documentation

* Additional documentation in the [docs folder](docs).

## Trust model

* The `bitcoind` binaries are the official [Bitcoin Core](https://bitcoincore.org) release binaries, downloaded over HTTPS and accepted only if the release `SHA256SUMS` carries valid signatures from at least **3 of 10 pinned release builders** (keys vendored in [`builder-keys/`](builder-keys), pinned by fingerprint — no keyserver involved). See [builder-keys/README.md](builder-keys/README.md).
* The base image is digest-pinned (`debian:stable-slim`, kept current by Renovate) and the release fails CI if Trivy finds any fixable HIGH/CRITICAL vulnerability in it.
* Images published to GHCR are signed at publish time with keyless Sigstore signatures (Fulcio certificate + Rekor log entry, issued via GitHub Actions OIDC).

### Verifying the image

With [cosign](https://github.com/sigstore/cosign) installed:

    cosign verify ghcr.io/sethforprivacy/bitcoind:latest \
      --certificate-identity 'https://github.com/sethforprivacy/docker-bitcoind/.github/workflows/update-image-on-push.yml@refs/heads/master' \
      --certificate-oidc-issuer https://token.actions.githubusercontent.com

The identity is pinned to this repository's publish workflow on `master`, so only images published from reviewed, merged code verify. All tags of a release (`latest`, the Bitcoin version, and the git SHA) point at the same signed digest, and the signature is recursive: it covers the multi-arch index and each architecture's image manifest.
