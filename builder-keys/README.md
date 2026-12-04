# Bitcoin Core release builder keys

Armored, minimally-exported public keys of the Bitcoin Core release builders
whose signatures on the release `SHA256SUMS` file this image accepts.

- **Source:** [`bitcoin-core/guix.sigs` → `builder-keys/`](https://github.com/bitcoin-core/guix.sigs/tree/main/builder-keys),
  the same repository Bitcoin Core's own
  [`contrib/verify-binaries`](https://github.com/bitcoin/bitcoin/blob/master/contrib/verify-binaries/README.md)
  documentation points to.
- **Selection:** the builders who signed recent `SHA256SUMS` releases
  (all eight signers of 32.1, plus `hebasto` and `laanwj` who signed recent
  prior releases). Kept as `export-minimal` (self-signatures only) to keep the
  files small and reviewable.
- **Pinning:** each file is named after the primary key fingerprint, and the
  Dockerfile pins the exact set of accepted fingerprints in
  `BITCOIN_CORE_SIGNATURES`. The build fails if a vendored key file's
  fingerprint is not in that list, and a signature only counts when the
  signing key's primary fingerprint is in the list.

Keys are vendored (rather than fetched from a keyserver at build time) so
that verification depends on no external keyserver being available, honest,
or current.

## Refreshing

When a new Bitcoin Core release is signed by fewer than three of the pinned
builders, the build will intentionally fail. To refresh the set:

```sh
git clone --depth 1 https://github.com/bitcoin-core/guix.sigs
export GNUPGHOME=$(mktemp -d)
gpg --import guix.sigs/builder-keys/*.gpg
# for each new signer fingerprint FPR:
gpg --armor --export-options export-minimal --export FPR > FPR.asc
```

then add the fingerprint to `BITCOIN_CORE_SIGNATURES` in the `Dockerfile`.

## Current keys

| Fingerprint | Builder |
|---|---|
| `0AD83877C1F0CD1EE9BD660AD7CC770B81FD22A8` | Ben Carman (benthecarman) |
| `152812300785C96444D3334D17565732E08E5E41` | Ava Chow (achow101) |
| `71A3B16735405025D447E8F274810B012346C9A6` | Wladimir J. van der Laan (laanwj) |
| `A8FC55F3B04BA3146F3492E79303B33A305224CB` | Sebastian Kung (TheCharlatan) |
| `D1DBF2C4B96F2DEBF4C16654410108112E7EA81F` | Hennadii Stepanov (hebasto) |
| `E61773CD6E01040E2F1BD78CE7E2984B6289C93A` | Matthew Zipkin (pinheadmz) |
| `E777299FC265DD04793070EB944D35F9AC3DB76A` | Michael Ford (fanquake) |
| `ED9BDF7AD6A55E232E84524257FF9BDBCC301009` | Sjors Provoost |
| `F4FC70F07310028424EFC20A8E4256593F177720` | Oliver Gugger (guggero) |
| `67AA5B46E7AF78053167FE343B8F814A784218F8` | Will Clark (willcl-ark) |
