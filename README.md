# 🟧 BitSovereignty Protocol

> **A Sovereign Bitcoin Investment Collective Powered by Stacks**

---

## 🧭 Overview

**BitSovereignty** is a decentralized Bitcoin-native investment collective built on the **Stacks** Layer 2 smart contract platform. It enables self-governing Bitcoin communities to pool STX capital, propose on-chain investment initiatives, and vote on treasury decisions with full transparency, security, and decentralization.

By combining **Bitcoin's security guarantees** with **Stacks' smart contract capabilities**, BitSovereignty bridges long-term value storage with programmable, time-locked, and community-directed capital deployment.

---

## ⚙️ System Architecture

BitSovereignty is implemented as a **DAO-style governance contract** that manages deposits, proposals, voting, and automated execution — all anchored to Bitcoin via Stacks.

### Key Components

| Component                    | Description                                                                            |
| ---------------------------- | -------------------------------------------------------------------------------------- |
| **Governance Tokens**        | Non-transferable tokens issued per STX deposit, representing voting power              |
| **Time-Locked Deposits**     | All STX deposits are locked for a minimum duration to prevent flash governance attacks |
| **Proposal Engine**          | On-chain mechanism for submitting, voting on, and executing investment proposals       |
| **Multi-Sig Security Model** | Contract-mediated STX transfers executed only after successful community approval      |
| **Voting System**            | Time-weighted and stake-proportional voting with anti-manipulation rules               |
| **Execution Engine**         | Automates STX disbursement to proposal recipients after expiry and approval            |

---

## 🏛️ Contract Architecture

The system is deployed as a single governance contract with the following functional modules:

### 🔐 Initialization

* `initialize-protocol`: One-time setup function callable only by the contract owner.

### 💰 Deposit & Withdrawal

* `join-collective(deposit-amount)`: Deposit STX to receive governance tokens.
* `exit-collective(withdrawal-amount)`: Withdraw STX after time-lock expiration by burning tokens.

### 📝 Governance

* `create-investment-proposal(...)`: Submit an investment proposal with duration, amount, and recipient.
* `cast-vote(proposal-id, approve)`: Vote for or against a proposal using governance tokens.
* `execute-proposal(proposal-id)`: Execute proposals post-expiry if approved.

### 🔍 Read-Only Queries

* `get-token-balance`, `get-total-supply`
* `get-deposit-status`, `get-proposal-details`, `get-user-vote`
* `get-protocol-stats`, `is-proposal-active`

---

## 🔄 Data Flow

```mermaid
flowchart TD
    A[User Deposits STX] --> B[Time-locked in Contract]
    B --> C[Governance Tokens Minted]
    C --> D[User Proposes or Votes]
    D --> E[Proposal Execution Logic]
    E --> F[STX Transferred to Recipient]
```

1. **User deposits STX** → tokens minted, recorded with unlock time.
2. **Governance token holders** submit or vote on proposals.
3. **Once expired and approved**, proposals execute STX transfer to specified recipient.
4. **Users may exit** and reclaim STX only after time-lock period.

---

## 🛡️ Security & Safeguards

* **Time-Locked Deposits**: Prevent governance attacks or rapid exits.
* **One-Vote Per Proposal**: Prevents double voting.
* **Proposal Constraints**: Enforce valid durations, recipients, and amounts.
* **Execution Safety**: STX transfers occur only after formal community approval and expiry.

---

## 🧪 Development & Testing

Clone the repository and use the [Clarinet](https://docs.stacks.co/docs/clarity/clarinet-cli/) toolchain for testing:

```bash
clarinet check        # Type checks
clarinet test         # Runs test suite
clarinet console      # Interact with the contract
```

---

## 📦 Protocol Constants

| Parameter             | Value                     |
| --------------------- | ------------------------- |
| Minimum Deposit       | `1_000_000` micro-STX     |
| Default Lock Period   | `1440` blocks (\~10 days) |
| Min Proposal Duration | `144` blocks (24h)        |
| Max Proposal Duration | `20160` blocks (14d)      |

---

## 📜 Licensing

This protocol is open-source and freely available under the [MIT License](LICENSE).

---

## 👨‍💻 Contributing

Pull requests, audits, and architectural reviews are welcome. Please open an issue for feature discussions or proposed changes.

---

## 🔗 Powered by

* **Bitcoin** – Security and base layer anchoring
* **Stacks** – Smart contract programmability
* **Clarity** – Predictable, secure smart contract language

---

**Built for the Bitcoin economy – Governed by You.**
