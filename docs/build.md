Building
========

Build the image locally:

        docker build -t bitcoind .

The build downloads the official Bitcoin Core release binaries for the target architecture and verifies them before use: the release `SHA256SUMS` must carry valid signatures from at least `MIN_SIGNATURES` (default 3) of the builder keys vendored in [`builder-keys/`](../builder-keys), and the tarball hashes must match. See the [trust model](../README.md#trust-model) in the README.

To build for a different platform (e.g. arm64 on an amd64 host):

        docker buildx build --platform linux/arm64 -t bitcoind .

## Custom uid/gid

By default the image runs `bitcoind` as a `bitcoin` user with uid/gid 1000. To bake in a different id — useful when a bind-mounted data directory is owned by another user — pass build args:

        docker build --build-arg USER_ID=$(id -u) --build-arg GROUP_ID=$(id -g) -t bitcoind .

Alternatively, keep the stock image and override at runtime with `docker run --user <uid>:<gid>`. Note that with `--user` the entrypoint cannot normalize ownership of the data directory, so it must already be writable by that user (use a real named volume or a bind mount with correct ownership).

## Auditing the signature threshold

`MIN_SIGNATURES` is a build arg, so you can raise it to audit how many of the pinned builders actually signed the current release before trusting it:

        docker build --build-arg MIN_SIGNATURES=100 .
        # fails with: "SHA256SUMS carries N valid signatures from pinned builders (need 100)"
