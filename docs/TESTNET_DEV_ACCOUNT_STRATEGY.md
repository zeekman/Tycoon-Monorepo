# Testnet Faucet & Dev Account Strategy (Issue #416)

> **Platform note:** Tycoon contracts run on **Stellar Soroban**, not NEAR Protocol.
> "Getting NEAR on testnet" maps to getting **testnet XLM** via Stellar Friendbot.
> All commands below use the `stellar` CLI.

---

## 1. Prerequisites

```bash
# Install Stellar CLI (one-time)
cargo install --locked stellar-cli --features opt

# Verify
stellar --version   # must be >= 21.0.0
```

---

## 2. Getting Testnet XLM (Friendbot)

Stellar testnet accounts are funded via **Friendbot** — a free faucet that gives 10,000 XLM to any new address.

### Automatic (via the dev account script)

```bash
./contract/scripts/create-dev-account.sh <your-github-handle>
```

This generates a keypair, stores it in the stellar CLI keystore, and calls Friendbot automatically.

### Manual

```bash
# Generate a keypair
stellar keys generate my-dev-key --network testnet --no-fund

# Get the address
stellar keys address my-dev-key

# Fund via Friendbot
curl "https://friendbot.stellar.org?addr=$(stellar keys address my-dev-key)"

# Verify balance
stellar account balance --account $(stellar keys address my-dev-key) --network testnet
```

**Limits:** Friendbot gives 10,000 XLM per account. Each contract deployment costs ~0.5–2 XLM in fees. You can re-fund the same address multiple times if needed.

---

## 3. Shared Dev Subaccounts Policy

### Rule: one personal subaccount per developer

Each developer deploys to their **own isolated account** on testnet. Never share a private key or deploy to a shared account.

| What | Convention |
|---|---|
| Identity name | `dev-<github-handle>` (e.g. `dev-alice`) |
| Created by | `./contract/scripts/create-dev-account.sh <handle>` |
| Stored in | `~/.config/stellar/identity/dev-<handle>.toml` (local only, never committed) |
| Shared? | No — each dev has their own funded account |

### Why not a shared account?

- Shared contract state causes test interference (see Section 5).
- Concurrent deployments from the same account cause sequence number conflicts.
- A single dev cannot accidentally overwrite another's initialized contract.

---

## 4. Deploying Contracts to Your Testnet Account

After running `create-dev-account.sh`:

```bash
cd contract

# Point to your dev identity
export DEPLOYER_ACCOUNT=$(stellar keys address dev-<your-handle>)

# Build
cargo build --target wasm32-unknown-unknown --release

# Deploy one contract (skip hash check for local dev builds)
./scripts/deploy.sh --network testnet --contract tycoon-token --skip-hash

# Or deploy all contracts in dependency order
for contract in tycoon-token tycoon-reward-system tycoon-collectibles tycoon-boost-system tycoon-game tycoon-main-game; do
  ./scripts/deploy.sh --network testnet --contract "$contract" --skip-hash
done
```

Contract IDs are written to `contract/deploy/deployed-contracts-testnet.txt` by the deploy script.

---

## 5. Limitations of Shared Contract State

Even with separate accounts, be aware of these testnet constraints:

| Limitation | Detail |
|---|---|
| **Ledger entry TTL** | Persistent storage entries expire after ~1 month of inactivity. Re-initialize if you get "entry not found" errors. |
| **No state isolation between runs** | If you initialize a contract and another dev calls it, state is shared. Use your own deployed instance. |
| **Testnet resets** | Stellar testnet resets approximately every 3 months. All contracts and balances are wiped. Watch the [Stellar status page](https://status.stellar.org). |
| **Sequence number conflicts** | Never run two deploy scripts in parallel from the same account — they will conflict on sequence numbers. |
| **No mainnet parity** | Testnet fees and ledger limits may differ slightly from mainnet. Always do a final dry-run before mainnet. |

---

## 6. Reset Procedure

### Reset your own dev contracts (re-deploy from scratch)

Stellar contracts cannot be deleted, but you can deploy a fresh instance:

```bash
# Re-deploy — this creates a new contract ID
./scripts/deploy.sh --network testnet --contract tycoon-token --skip-hash

# Update your local .env with the new contract IDs
# (contract/deploy/deployed-contracts-testnet.txt is updated automatically)
```

### Full account reset (after testnet wipe or key rotation)

```bash
# Re-fund your existing address
curl "https://friendbot.stellar.org?addr=$(stellar keys address dev-<your-handle>)"

# Or generate a completely fresh identity
stellar keys generate dev-<your-handle>-2 --network testnet --no-fund
curl "https://friendbot.stellar.org?addr=$(stellar keys address dev-<your-handle>-2)"
```

### After a testnet network reset

Stellar testnet resets wipe all ledger state. When this happens:

1. Re-fund your account via Friendbot (your keypair is still valid, balance is just reset).
2. Re-deploy all contracts.
3. Re-initialize each contract (see `DEPLOYMENT_RUNBOOK.md` §7).
4. Update `contract/deploy/deployed-contracts-testnet.txt` with new contract IDs.

---

## 7. Avoiding Shared Contract Pollution

- **Always deploy your own instance** — never call `initialize` on a contract someone else deployed.
- **Never commit `.env` files** with testnet contract IDs — these are personal to your dev environment.
- **Use `--skip-hash` only on testnet** — never on mainnet.
- **Don't leave test state in shared contracts** — if you accidentally initialize a shared contract, notify the team so others know the state is dirty.
- **Prefix your test data** — if you must use a shared contract, prefix account IDs or token names with your handle to avoid collisions.

---

## 8. New Dev Onboarding Checklist

A new developer can be fully set up and deploy to testnet in under 10 minutes:

```
[ ] 1. Install stellar CLI:
        cargo install --locked stellar-cli --features opt

[ ] 2. Create and fund your dev account:
        ./contract/scripts/create-dev-account.sh <your-github-handle>

[ ] 3. Build contracts:
        cd contract && cargo build --target wasm32-unknown-unknown --release

[ ] 4. Deploy to testnet:
        export DEPLOYER_ACCOUNT=$(stellar keys address dev-<your-handle>)
        ./scripts/deploy.sh --network testnet --contract tycoon-token --skip-hash

[ ] 5. Verify deployment:
        ./scripts/verify-deploy.sh --network testnet

[ ] 6. Initialize contracts (see DEPLOYMENT_RUNBOOK.md §7)

[ ] 7. Confirm contract IDs written to deploy/deployed-contracts-testnet.txt

[ ] 8. Copy contract IDs to your local .env (never commit this file)
```

---

*Generated for Issue #416 — Last updated: 2026-03-28*
