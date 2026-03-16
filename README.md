# Decentralized Crowdfunding DApp

A blockchain-based crowdfunding application built on Ethereum using Solidity and Hardhat. This project implements a two-contract system with KYC (Know Your Customer) identity verification gating campaign creation, while allowing anyone to contribute ETH to active campaigns.

**Course:** Blockchain & Cryptocurrency — Assignment 2
**Author:** Abubakar (22L-6559)

---

## Table of Contents

- [Overview](#overview)
- [Architecture](#architecture)
- [Smart Contracts](#smart-contracts)
  - [KYCRegistry_Abubakar.sol](#kycregistry_abubakarsol)
  - [Crowdfunding_Abubakar.sol](#crowdfunding_abubakarsol)
- [Security Features](#security-features)
- [Project Structure](#project-structure)
- [Prerequisites](#prerequisites)
- [Installation](#installation)
- [Usage](#usage)
  - [Start Local Node](#start-local-node)
  - [Compile Contracts](#compile-contracts)
  - [Deploy Contracts](#deploy-contracts)
  - [Run Tests](#run-tests)
- [Restarting the Server (After Every Node Restart)](#full-dev-workflow-after-every-node-restart)
- [Deployed Addresses (Local)](#deployed-addresses-local)
- [Frontend Integration](#frontend-integration)
- [Tech Stack](#tech-stack)

---

## Overview

This DApp enables:

1. **KYC Verification** — Users submit identity details (name + CNIC) for admin review. Only approved users can create campaigns.
2. **Campaign Creation** — KYC-verified users can create fundraising campaigns with a title, description, and ETH goal.
3. **Contributions** — Any Ethereum address can contribute ETH to any active campaign.
4. **Fund Withdrawal** — Campaign creators can withdraw raised funds once the goal is reached.

---

## Architecture

```
┌─────────────────────────────────────────────────────────────┐
│                        User / Frontend                      │
└───────────────────────────┬─────────────────────────────────┘
                            │ ethers.js / web3
           ┌────────────────┴─────────────────┐
           │                                  │
┌──────────▼───────────┐          ┌───────────▼──────────────┐
│  KYCRegistry_Abubakar │◄────────│  Crowdfunding_Abubakar   │
│                       │  cross- │                          │
│  - submitKYC()        │  contract│  - createCampaign()     │
│  - approveKYC()       │  call   │  - contribute()          │
│  - rejectKYC()        │         │  - withdrawFunds()       │
│  - isVerified()       │         │  - getCampaigns()        │
└───────────────────────┘         └──────────────────────────┘
         Admin-controlled                 Open contributions
```

The `Crowdfunding` contract holds a reference to `KYCRegistry` and calls `isVerified(msg.sender)` on every `createCampaign` call.

---

## Smart Contracts

### KYCRegistry_Abubakar.sol

Manages identity verification for campaign creators.

**State:**
- `address public admin` — Set to deployer at construction; cannot be transferred.
- `mapping(address => KYCRequest) private kycRequests`

**KYC Status Lifecycle:**
```
None ──► Pending ──► Approved
                └──► Rejected ──► Pending (re-submission allowed)
```

**Functions:**

| Function | Access | Description |
|---|---|---|
| `submitKYC(name, cnic)` | Any user | Submit a KYC request with name and CNIC number |
| `approveKYC(address)` | Admin only | Approve a pending KYC request |
| `rejectKYC(address)` | Admin only | Reject a pending KYC request (allows re-submission) |
| `isVerified(address)` | Public view | Returns `true` if the address is KYC-approved |
| `getKYCStatus(address)` | Public view | Returns the raw `KYCStatus` enum value |

**Events:** `KYCSubmitted`, `KYCApproved`, `KYCRejected`

---

### Crowdfunding_Abubakar.sol

Core crowdfunding logic. Requires a `KYCRegistry` address at deployment.

**Campaign Struct:**
```solidity
struct Campaign {
    string title;
    string description;
    uint256 goal;         // in wei
    uint256 amountRaised; // in wei
    address payable creator;
    bool completed;       // true when goal is met
    bool withdrawn;       // true after creator withdraws
}
```

**Functions:**

| Function | Access | Description |
|---|---|---|
| `createCampaign(title, description, goal)` | KYC-verified only | Creates a new campaign |
| `contribute(campaignId)` | Anyone, payable | Sends ETH to a campaign; marks `completed` when goal met |
| `withdrawFunds(campaignId)` | Creator only | Withdraws all raised ETH (requires goal met, not already withdrawn) |
| `getCampaigns()` | Public view | Returns all campaigns as an array |
| `getCampaign(id)` | Public view | Returns a single campaign by index |
| `getCampaignCount()` | Public view | Returns total number of campaigns |

**Events:** `CampaignCreated`, `ContributionReceived`, `FundsWithdrawn`

---

## Security Features

- **Re-entrancy Protection** — `campaign.withdrawn = true` is set *before* the ETH transfer in `withdrawFunds` (Checks-Effects-Interactions pattern).
- **Low-level `.call` for Transfers** — Uses `call{value: amount}("")` instead of deprecated `.transfer`/`.send`, making it safe for smart contract recipients.
- **Solidity 0.8.x Overflow Protection** — Arithmetic overflow/underflow reverts automatically; no SafeMath needed.
- **KYC Access Control** — Cross-contract live call prevents non-verified addresses from creating campaigns.
- **Gas Optimization** — String parameters use `calldata`; state-mutating functions use `storage` references to avoid unnecessary copies.

---

## Project Structure

```
crowdfunding/
├── contracts/
│   ├── KYCRegistry_Abubakar.sol      # KYC identity verification contract
│   ├── Crowdfunding_Abubakar.sol     # Main crowdfunding contract
│   └── Lock.sol                      # Hardhat boilerplate (unused)
├── ignition/
│   ├── modules/
│   │   ├── Crowdfunding.js           # Deployment script for both contracts
│   │   └── Lock.js                   # Hardhat boilerplate deploy script
│   └── deployments/
│       └── chain-31337/              # Local deployment records
│           ├── deployed_addresses.json
│           └── journal.jsonl
├── test/
│   └── Lock.js                       # Hardhat boilerplate tests
├── artifacts/                        # Compiled ABIs & bytecode (generated)
├── cache/                            # Hardhat build cache (generated)
├── contracts.js                      # Auto-generated ABIs + addresses for frontend
├── hardhat.config.js                 # Hardhat configuration
├── CONTRACTS_EXPLANATION.md         # Detailed line-by-line contract documentation
└── package.json
```

---

## Prerequisites

- [Node.js](https://nodejs.org/) v18+
- npm v9+
- A browser wallet like [MetaMask](https://metamask.io/) (for frontend interaction)

---

## Installation

```bash
# Clone the repository
git clone <repository-url>
cd crowdfunding

# Install dependencies
npm install
```

---

## Usage

### Start Local Node

```bash
npx hardhat node
```

This starts a local Hardhat network at `http://127.0.0.1:8545` (chainId: 31337) and prints 20 funded test accounts.

### Compile Contracts

```bash
npx hardhat compile
```

Compiled artifacts (ABIs + bytecode) are output to the `artifacts/` directory.

### Deploy Contracts

In a separate terminal (while the node is running):

```bash
npx hardhat ignition deploy ./ignition/modules/Crowdfunding.js --network localhost
```

This deploys `KYCRegistry_Abubakar` first, then `Crowdfunding_Abubakar` with the registry address injected automatically.

### Run Tests

```bash
# Run all tests
npx hardhat test

# Run with gas usage report
REPORT_GAS=true npx hardhat test

# Run with code coverage
npx hardhat coverage
```

---

## Full Dev Workflow (After Every Node Restart)

> **Important:** Every time you restart the Hardhat node, the blockchain state is wiped and contracts are deployed at new addresses. You must follow all steps below — skipping any step will cause `Connection Error: could not decode result data` or stale nonce errors.

### Step 1 — Start the Hardhat node

In the `crowdfunding/` directory:

```bash
npx hardhat node
```

Keep this terminal open. The node runs at `http://127.0.0.1:8545`.

### Step 2 — Redeploy contracts

In a second terminal (`crowdfunding/` directory), while the node from Step 1 is running:

```bash
npx hardhat ignition deploy ignition/modules/Crowdfunding.js --network localhost
```

This deploys `KYCRegistry_Abubakar` first, then `Crowdfunding_Abubakar` with the registry address injected.

### Step 3 — Re-export `contracts.js`

```bash
npx hardhat run scripts/export-frontend.js --network localhost
```

This regenerates `contracts.js` at the project root with the new deployed addresses and ABIs.

---

## Deployed Addresses (Local)

After deployment to the local Hardhat network (chain ID: 31337):

| Contract | Address |
|---|---|
| `KYCRegistry_Abubakar` | `0x5FbDB2315678afecb367f032d93F642f64180aa3` |
| `Crowdfunding_Abubakar` | `0xe7f1725E7734CE288F8367e1Bb143E90bb3F0512` |

> These addresses are deterministic for the default Hardhat node and are baked into `contracts.js`.

---

## Frontend Integration

`contracts.js` at the project root exports ABIs and deployed addresses for frontend consumption:

```js
import {
  KYC_REGISTRY_ADDRESS,
  CROWDFUNDING_ADDRESS,
  KYC_REGISTRY_ABI,
  CROWDFUNDING_ABI
} from './contracts.js';
```

Use with [ethers.js](https://docs.ethers.org/):

```js
import { ethers } from 'ethers';
import { CROWDFUNDING_ADDRESS, CROWDFUNDING_ABI } from './contracts.js';

const provider = new ethers.BrowserProvider(window.ethereum);
const signer = await provider.getSigner();
const crowdfunding = new ethers.Contract(CROWDFUNDING_ADDRESS, CROWDFUNDING_ABI, signer);

// Create a campaign (must be KYC-verified first)
await crowdfunding.createCampaign("My Campaign", "Description", ethers.parseEther("1.0"));

// Contribute 0.5 ETH to campaign #0
await crowdfunding.contribute(0, { value: ethers.parseEther("0.5") });

// Withdraw funds (campaign creator only, after goal is met)
await crowdfunding.withdrawFunds(0);
```

---

## Tech Stack

| Layer | Technology |
|---|---|
| Smart Contract Language | Solidity 0.8.28 |
| Development Framework | Hardhat 2.28.6 |
| Deployment | Hardhat Ignition |
| Testing | Mocha + Chai |
| Local Blockchain | Hardhat Network (localhost:8545) |
| ABI/Type Generation | TypeChain (ethers-v6) |
| Gas Reporting | hardhat-gas-reporter |
| Code Coverage | solidity-coverage |
| Contract Verification | @nomicfoundation/hardhat-verify |
#   C r o w d f u n d i n g - B a c k e n d  
 