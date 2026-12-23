# 🛡️ EtherShield

A hands-on Ethereum smart contract security lab. Each round builds a **real vulnerability**, demonstrates a **working exploit** against it, documents the **audit findings**, then implements and verifies a **fix** — with before/after numbers as proof, not just theory.

Built with [Foundry](https://getfoundry.sh/) (Solidity, Forge, Anvil) and audited with Forge's built-in linter and [Slither](https://github.com/crytic/slither).

---

## Prerequisites

- [Foundry](https://getfoundry.sh/) (Forge, Cast, Anvil)
- Python 3.8+ (optional, only needed for running Slither audits)

## Getting started

Clone the repo **with its submodules** (forge-std and OpenZeppelin are pulled in as git submodules — a plain clone will leave `lib/` empty):

```bash
git clone --recurse-submodules https://github.com/itidell/EtherShield.git
cd EtherShield
```

If you already cloned without `--recurse-submodules`, pull them in with:

```bash
git submodule update --init --recursive
```

Build the project:

```bash
forge build
```

Run the tests:

```bash
forge test -vv
```

(Optional) Install Slither for static analysis:

```bash
pip install -r requirements.txt
slither .
```

---

## What's inside

Each vulnerability has two versions:
- `src/vulnerable/` — intentionally broken contracts
- `src/secure/` — the fixed versions
- `test/` — Forge tests that **prove** both the exploit and the fix, with real ETH balances before and after

| # | Vulnerability | Vulnerable Contract | Secure Contract | Test |
|---|---|---|---|---|
| 1 | Reentrancy | `VulnerableBank.sol` | `SecureBank.sol` | `VulnerableBank.t.sol` / `SecureBank.t.sol` |
| 2 | Access Control | `VulnerableVault.sol` | `SecureVault.sol` | `VulnerableVault.t.sol` / `SecureVault.t.sol` |
| 3 | tx.origin Authentication | `TxOriginVault.sol` | `SecureTxOriginVault.sol` | `TxOriginVault.t.sol` / `SecureTxOriginVault.t.sol` |
| 4 | Signature Replay | `SignatureVault.sol` | `SecureSignatureVault.sol` | `SignatureVault.t.sol` / `SecureSignatureVault.t.sol` |
| 5 | Front-running / MEV | `BountyVault.sol` | `SecureBountyVault.sol` | `BountyVault.t.sol` / `SecureBountyVault.t.sol` |
| 6 | Denial of Service | `DosAuction.sol` | `SecureDosAuction.sol` | `DosAuction.t.sol` / `SecureDosAuction.t.sol` |

---

## 1. Reentrancy

A bank sends ETH **before** updating the user's balance, letting an attacker's `receive()` function recursively withdraw before the balance is ever set to zero.

**Fix:** update the balance *before* making the external call (checks-effects-interactions pattern).

| | Vulnerable | Secure |
|---|---|---|
| Bank before | 10 ETH | 10 ETH |
| Bank after attack | 0 ETH (drained) | 10 ETH (safe) |
| Attacker balance | 11 ETH (stole 10) | 1 ETH (only its own deposit) |

---

## 2. Access Control

`withdrawAll()` had no check on who was calling it — any address could drain the entire vault, not just the owner.

**Fix:** added `require(msg.sender == owner, "Not the owner")`.

| | Vulnerable | Secure |
|---|---|---|
| Vault before | 5 ETH | 5 ETH |
| Vault after random address calls withdrawAll | 0 ETH (drained by a stranger) | 5 ETH (blocked) |

*Note: not flagged by Forge's linter or Slither — found through manual review.*

---

## 3. tx.origin Authentication

The vault checked `tx.origin == owner` instead of `msg.sender == owner`. An attacker tricks the owner into calling a malicious contract, which then calls the vault on the owner's behalf. Since `tx.origin` still equals the owner, the check passes — but the money is sent to the attacker's contract (`msg.sender`), not the owner.

**Fix:** check `msg.sender == owner` instead.

| | Vulnerable | Secure |
|---|---|---|
| Vault before | 5 ETH | 5 ETH |
| Vault after owner is tricked | 0 ETH (drained) | 5 ETH (blocked) |
| Scam contract's take | 5 ETH | 0 ETH |
| Owner's own balance | Unchanged — never received anything | Unchanged |

---

## 4. Signature Replay

A valid off-chain signature authorizing a withdrawal could be submitted to the contract **multiple times**, since the contract never tracked which signatures had already been used.

**Fix:** track used message hashes in a mapping and reject any repeat.

| | Vulnerable | Secure |
|---|---|---|
| Vault before | 10 ETH | 10 ETH |
| After 1st withdrawal (legit) | 9 ETH | 9 ETH |
| After 2nd withdrawal (same signature replayed) | 8 ETH (paid twice) | 9 ETH (blocked, "Signature already used") |

*Note: not flagged by Forge's linter or Slither — found through manual review.*

---

## 5. Front-running / MEV

A "first correct answer wins" bounty exposes the answer in the public mempool the moment it's submitted. A bot watching pending transactions can copy the answer and pay higher gas to get confirmed first — stealing the reward from whoever actually solved it.

**Fix:** commit-reveal scheme — players first submit a hash of (answer + secret), then later reveal the answer and secret. A bot can copy the *reveal* but has no matching *commitment* tied to its own address, so the check fails.

| | Vulnerable (direct submit) | Secure (commit-reveal) |
|---|---|---|
| Bot copies the answer and front-runs | Wins the bounty (5 ETH) | Blocked — "Invalid reveal" |
| Original solver | Gets nothing | Gets the full bounty (5 ETH) |

*Note: this vulnerability lives at the transaction-ordering/mempool level, not in the contract logic — it can't be caught by static analysis, and the fix requires a structural redesign rather than a single check.*

---

## 6. Denial of Service

An auction refunds the previous highest bidder **inside** the same transaction as a new bid. If the previous bidder is a contract with no `receive()` function, that refund fails — and since the refund is wrapped in a `require`, it permanently blocks every future bid, freezing the auction forever.

**Fix:** pull-payment pattern — instead of sending the refund immediately, record it in a `pendingReturns` mapping. The outbid party withdraws it themselves, in their own transaction, so their own failure to receive ETH can no longer block anyone else.

| | Vulnerable (push payment) | Secure (pull payment) |
|---|---|---|
| Malicious contract becomes highest bidder | ✅ | ✅ |
| Legitimate user tries to outbid | Reverts — "Refund failed", auction frozen forever | Succeeds — becomes the new highest bidder |
| Malicious contract's stolen ETH | Stuck in the contract, blocking everyone | Sitting in `pendingReturns`, claimable, harms no one else |

*Note: Slither flagged a secondary reentrancy issue on the same function, but not the core DoS logic itself — confirming this vulnerability class also required manual review.*

---

## Auditing

Two layers of static analysis were used throughout this project:

```bash
forge build --force
```

Forge's built-in linter catches well-known patterns automatically — reentrancy and tx.origin misuse were both flagged this way.

```bash
pip install -r requirements.txt
slither .
```

[Slither](https://github.com/crytic/slither) was run against the full project and confirmed the same findings (reentrancy, tx.origin, arbitrary-send-eth), plus additional code-quality observations in dependencies.

**Neither tool caught** Access Control, Signature Replay, Front-running/MEV, or the core Denial of Service logic — all four required manual review of the contract's intended business logic rather than generic pattern matching. This is itself one of the key findings of this project: static analysis tools are a valuable first pass, but they cannot replace understanding what a contract is *supposed* to do.

---

## License

MIT