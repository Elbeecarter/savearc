# 💰 SaveArc — Smart Contracts on Arc Network

> Solidity smart contracts powering community-powered USDC savings for Africa

[![Arc Network](https://img.shields.io/badge/Arc-Mainnet-orange)](https://arc.io)
[![Solidity](https://img.shields.io/badge/Solidity-0.8.20-blue)](https://soliditylang.org/)
[![License](https://img.shields.io/badge/License-MIT-green)](./LICENSE)

## 🌍 Overview

SaveArc digitizes Africa's traditional Ajo/Esusu rotating savings groups using smart contracts on Arc Network. All savings are denominated in USDC — zero inflation risk for Nigerian users.

## 📍 Deployed Contracts (Arc Mainnet — Chain ID: 5042)

| Contract | Address | Explorer |
|----------|---------|---------|
| PersonalVault | `0x6eD021481140a6B385dfc45d9c8B4F5D583Da1ab` | [View](https://explorer.arc.io/address/0x6eD021481140a6B385dfc45d9c8B4F5D583Da1ab) |
| CommunityPool | `0x1a3729b5ddc9A0FC9d5D21857539bCE460ac91D2` | [View](https://explorer.arc.io/address/0x1a3729b5ddc9A0FC9d5D21857539bCE460ac91D2) |

Both contracts deployed on Arc Mainnet launch day — September 24, 2026.

## ✅ Features

### PersonalVault.sol
- Create savings goals with customizable targets and deadlines
- Time-locked deposits (7 to 180 days)
- Emergency withdrawal with 10% penalty
- 0.5% platform fee (capped at $5)
- USDC as savings currency

### CommunityPool.sol
- Create and join Ajo rotating savings pools (3-50 members)
- Automated USDC contributions per cycle
- Trustless payout to current recipient
- Weekly or monthly cycles
- 0.3% platform fee

## 🔵 Circle Products Integrated

- **USDC** — Native savings currency and gas token on Arc Network
- Contract: `0x3600000000000000000000000000000000000000`

## 🚀 Setup

```bash
git clone https://github.com/Elbeecarter/savearc
cd savearc
npm install
cp .env.example .env
# Add your private key to .env
npm run compile
npm run deploy:mainnet
```

## 🔗 Links

- **Live App**: https://savearc.vercel.app
- **Frontend**: https://github.com/Elbeecarter/savearc-frontend
- **AI Agent**: https://github.com/Elbeecarter/savearc-agent
- **Twitter**: https://twitter.com/SaveArcHQ
- **Explorer**: https://explorer.arc.io

## 🌍 Built for Nigeria and Africa
