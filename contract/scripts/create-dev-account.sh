#!/usr/bin/env bash
# =============================================================================
# create-dev-account.sh — Create and fund a personal dev subaccount on testnet
#
# Usage:
#   ./contract/scripts/create-dev-account.sh <your-github-handle>
#
# What it does:
#   1. Generates a fresh Stellar keypair for your dev account
#   2. Funds it via Friendbot (10,000 XLM testnet)
#   3. Saves the identity to stellar CLI's secure keystore
#   4. Prints the account address for use in deployments
#
# Requirements:
#   - stellar CLI installed: cargo install stellar-cli --features opt
#   - curl
# =============================================================================

set -euo pipefail

HANDLE="${1:-}"
if [[ -z "$HANDLE" ]]; then
  echo "Usage: $0 <your-github-handle>"
  echo "Example: $0 alice"
  exit 1
fi

IDENTITY="dev-${HANDLE}"
NETWORK="testnet"
FRIENDBOT_URL="https://friendbot.stellar.org"

echo "==> Creating stellar identity: ${IDENTITY}"

# Check if identity already exists
if stellar keys address "$IDENTITY" &>/dev/null 2>&1; then
  echo "Identity '${IDENTITY}' already exists."
  ADDRESS=$(stellar keys address "$IDENTITY")
  echo "Address: ${ADDRESS}"
else
  stellar keys generate "$IDENTITY" --network "$NETWORK" --no-fund
  ADDRESS=$(stellar keys address "$IDENTITY")
  echo "Generated address: ${ADDRESS}"
fi

echo "==> Funding via Friendbot..."
RESPONSE=$(curl -sf "${FRIENDBOT_URL}?addr=${ADDRESS}" || true)
if echo "$RESPONSE" | grep -q '"successful": true'; then
  echo "Funded successfully."
elif echo "$RESPONSE" | grep -q 'createAccountAlreadyExist'; then
  echo "Account already funded on testnet."
else
  # Try the newer Friendbot endpoint
  curl -sf "https://friendbot.stellar.org/?addr=${ADDRESS}" -o /dev/null && echo "Funded." || \
    echo "Warning: Friendbot may have failed. Check https://laboratory.stellar.org/#account-creator"
fi

echo ""
echo "==> Dev account ready"
echo "    Identity : ${IDENTITY}"
echo "    Address  : ${ADDRESS}"
echo "    Network  : testnet"
echo ""
echo "To deploy a contract with this account:"
echo "  export DEPLOYER_ACCOUNT=\"${ADDRESS}\""
echo "  ./contract/scripts/deploy.sh --network testnet --contract tycoon-token"
echo ""
echo "To reset (wipe and recreate):"
echo "  ./contract/scripts/create-dev-account.sh ${HANDLE} --reset"
