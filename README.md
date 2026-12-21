# 🛡️ EtherShield

A hands-on Ethereum smart contract security lab. Each round builds a **real vulnerability**, demonstrates a **working exploit** against it, documents the **audit findings**, then implements and verifies a **fix** — with before/after numbers as proof, not just theory.

Built with [Foundry](https://getfoundry.sh/) (Solidity, Forge, Anvil) and audited with Forge's built-in linter.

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

*Note: not flagged by Forge's linter — found through manual review.*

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

## Running the tests

```bash
forge install
forge build

# Run every test
forge test -vv

# Run a specific round
forge test --match-path test/VulnerableBank.t.sol -vv
forge test --match-path test/SecureBank.t.sol -vv
```

## Auditing

```bash
forge build --force
```

Forge's built-in linter flags several real patterns automatically (reentrancy, tx.origin misuse). Access control and signature replay were **not** caught automatically — both required manual review of business logic.

---

## License

MIT
