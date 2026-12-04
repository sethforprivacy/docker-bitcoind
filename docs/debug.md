# Debugging

## Things to check

* **RAM** — `bitcoind` typically wants at least 2 GB (raise `dbcache` if you have more to spare).
* **Disk** — the mainnet blockchain grows continuously; plan for roughly 1 TB.

## Logs

    docker logs -f bitcoind-node

## Health check

The image ships a `HEALTHCHECK` that probes the local RPC with `bitcoin-cli getblockchaininfo`. Check its status with:

    docker inspect --format '{{.State.Health.Status}}' bitcoind-node

## RPC smoke test

    docker exec bitcoind-node bitcoin-cli getblockchaininfo

`bitcoin-cli` reads its credentials from the same generated `bitcoin.conf` the daemon uses.

## Shell access

Run a one-off shell the same way the node runs (it will not share state with a running container):

    docker run -v bitcoind-data:/bitcoin/.bitcoin --rm -it ghcr.io/sethforprivacy/bitcoind bash -l

Or attach to a running container:

    docker exec -it bitcoind-node bash -l
