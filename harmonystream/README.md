# 🎶 Music NFT with Royalties Smart Contract

This project is a **Clarity smart contract** for managing **Music NFTs** with built-in **royalty distribution**, **streaming payments**, **fan engagement**, and **licensing**.  
It enables artists to mint tracks as NFTs, receive automatic royalty payments, and allow fans to support their favorite creators.

---

## ✨ Features

- **NFT Minting**  
  - Mint unique music tracks as non-fungible tokens (`music-nft`).
  - Attach detailed metadata: title, album, genre, duration, IPFS hash, collaborators, cover art, etc.

- **Royalty Distribution**  
  - Automatic payout of streaming revenue and tips.
  - Configurable royalty splits (artist, producer, songwriter, label, collaborators).
  - Platform fee support (default: 2.5%).

- **Streaming & Revenue Tracking**  
  - Tracks play sessions (listener, duration, timestamp, device, location).
  - Collects micropayments for plays.
  - Records total plays and revenue per track.

- **Licensing System**  
  - Issue licenses for sync, mechanical, performance, and more.
  - Supports exclusive/non-exclusive deals.
  - Defines scope, territory, start/end dates, and fee payments.

- **Fan Engagement**  
  - Fans can **tip artists** directly via the contract.
  - Support records track tips, favorites, and engagement history.
  - Toggle favorites on tracks.

- **Playlists**  
  - Create public or private playlists.
  - Add up to 50 tracks per playlist.
  - Tracks playlist plays and engagement.

- **Charting & Rankings (basic)**  
  - Weekly charts map tracks to positions, plays, and revenue.

---

## 📂 Contract Structure

- **NFT Token**  
  `define-non-fungible-token music-nft uint`

- **Core Maps & Vars**
  - `track-info` → basic track details.
  - `track-metadata` → extended metadata (lyrics, producers, studio info).
  - `royalty-splits` → royalty distribution percentages.
  - `play-sessions` → per-play history.
  - `royalty-earnings` → cumulative and pending payouts.
  - `usage-licenses` → license agreements.
  - `playlists` → user-created playlists.
  - `fan-support` → tipping and favorites.
  - `weekly-charts` → rankings data.

- **Counters**
  - `track-counter` → total tracks minted.
  - `session-counter` → play session IDs.
  - `license-counter` → licensing IDs.
  - `playlist-counter` → playlist IDs.

---

## 🚀 Key Functions

### 🎵 NFT & Metadata
- `mint-music-nft` → Mint a new music NFT with metadata.
- `update-metadata` → Update extended metadata.

### 💰 Royalties & Earnings
- `set-royalty-splits` → Set royalty distribution.
- `play-track` → Play a track, pay royalties, log session.
- `tip-artist` → Tip the artist directly.
- `get-earnings` → Query earnings per recipient.

### 📜 Licensing
- `create-license` → Create a usage license (sync, performance, etc.).
- `get-license` → Fetch license details.

### 🎧 Playlists & Charts
- `create-playlist` → Create a playlist.
- `add-to-playlist` → Add a track to a playlist.
- `get-playlist` → Get playlist details.

### 🤝 Fan Support
- `toggle-favorite` → Mark/unmark a track as favorite.
- `get-fan-support` → Fetch fan support details.

### ⚙️ Admin
- `set-platform-fee` → Change platform fee (max 10%).
- `toggle-streaming` → Enable/disable streaming globally.
- `get-platform-info` → Get platform-wide stats.

---
