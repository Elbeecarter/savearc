import { network } from "hardhat";
import { ethers } from "ethers";
import * as dotenv from "dotenv";
import fs from "fs";
dotenv.config();

async function main() {
  console.log("🚀 Deploying SaveArc to Arc Testnet...\n");

  const provider = new ethers.JsonRpcProvider(process.env.ARC_TESTNET_RPC_URL);
  const wallet = new ethers.Wallet(process.env.PRIVATE_KEY, provider);

  console.log("📍 Deploying with address:", wallet.address);

  const bal = await provider.getBalance(wallet.address);
  console.log("💰 Balance:", ethers.formatUnits(bal, 6), "USDC\n");

  const USDC_ADDRESS = "0x3600000000000000000000000000000000000000";
  const TREASURY = process.env.TREASURY_ADDRESS || wallet.address;

  // Load artifacts
  const vaultArtifact = JSON.parse(fs.readFileSync("./artifacts/contracts/PersonalVault.sol/PersonalVault.json", "utf8"));
  const poolArtifact = JSON.parse(fs.readFileSync("./artifacts/contracts/CommunityPool.sol/CommunityPool.json", "utf8"));

  // Deploy PersonalVault
  console.log("1️⃣  Deploying PersonalVault...");
  const VaultFactory = new ethers.ContractFactory(vaultArtifact.abi, vaultArtifact.bytecode, wallet);
  const vault = await VaultFactory.deploy(USDC_ADDRESS, TREASURY);
  await vault.waitForDeployment();
  const vaultAddress = await vault.getAddress();
  console.log("✅ PersonalVault:", vaultAddress);
  console.log("   🔍 https://testnet.arcscan.app/address/" + vaultAddress + "\n");

  // Deploy CommunityPool
  console.log("2️⃣  Deploying CommunityPool...");
  const PoolFactory = new ethers.ContractFactory(poolArtifact.abi, poolArtifact.bytecode, wallet);
  const pool = await PoolFactory.deploy(USDC_ADDRESS, TREASURY);
  await pool.waitForDeployment();
  const poolAddress = await pool.getAddress();
  console.log("✅ CommunityPool:", poolAddress);
  console.log("   🔍 https://testnet.arcscan.app/address/" + poolAddress + "\n");

  console.log("═══════════════════════════════════════════");
  console.log("📋 DEPLOYMENT SUMMARY");
  console.log("═══════════════════════════════════════════");
  console.log("Network:       Arc Testnet (Chain ID: 5042002)");
  console.log("PersonalVault:", vaultAddress);
  console.log("CommunityPool:", poolAddress);
  console.log("USDC:         ", USDC_ADDRESS);
  console.log("Treasury:     ", TREASURY);
  console.log("═══════════════════════════════════════════");
}

main().catch((error) => {
  console.error("❌ Deployment failed:", error);
  process.exit(1);
});
