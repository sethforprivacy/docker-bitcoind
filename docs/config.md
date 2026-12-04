bitcoind config tuning
======================

On first start, if no `bitcoin.conf` exists, one is generated with a random 33-byte RPC password. Environment variables shape that generated config:

| Variable | Default | Purpose |
|---|---|---|
| `REGTEST` | `0` | Set to `1` to run on regtest |
| `DISABLEWALLET` | `1` | Set to `0` to enable the wallet |
| `PRINTTOCONSOLE` | `1` | Log to stdout (`docker logs`) |
| `RPCUSER` | `bitcoinrpc` | RPC user written to the generated config |
| `RPCPASSWORD` | random | RPC password (random if unset) |

Example:

        docker run -v bitcoind-data:/bitcoin/.bitcoin --name=bitcoind-node -d \
            -p 8333:8333 \
            -p 127.0.0.1:8332:8332 \
            -e REGTEST=0 \
            -e DISABLEWALLET=1 \
            -e RPCUSER=mysecretrpcuser \
            -e RPCPASSWORD=mysecretrpcpassword \
            ghcr.io/sethforprivacy/bitcoind

Environment variables only apply when the config file is first generated; an existing `bitcoin.conf` is never modified. To retrieve the generated credentials:

        docker exec bitcoind-node cat /bitcoin/.bitcoin/bitcoin.conf

For anything more advanced, mount your own config file instead:

        docker run -v bitcoind-data:/bitcoin/.bitcoin --name=bitcoind-node -d \
            -p 8333:8333 \
            -p 127.0.0.1:8332:8332 \
            -v /etc/mybitcoin.conf:/bitcoin/.bitcoin/bitcoin.conf \
            ghcr.io/sethforprivacy/bitcoind

Any arguments passed to the container are forwarded to `bitcoind` verbatim, so one-off flags work too:

        docker run ghcr.io/sethforprivacy/bitcoind:latest -printtoconsole -dbcache=2048
