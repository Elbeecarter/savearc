import { ethers } from "ethers";
import * as dotenv from "dotenv";
import fs from "fs";
dotenv.config();

async function main() {
  const provider = new ethers.JsonRpcProvider(process.env.ARC_TESTNET_RPC_URL);
  const wallet = new ethers.Wallet(process.env.PRIVATE_KEY, provider);

  console.log("🔗 Connected:", wallet.address);

  // Load ABIs
  const vaultArtifact = JSON.parse(fs.readFileSync("./artifacts/contracts/PersonalVault.sol/PersonalVault.json", "utf8"));
  const poolArtifact = JSON.parse(fs.readFileSync("./artifacts/contracts/CommunityPool.sol/CommunityPool.json", "utf8"));

  const vault = new ethers.Contract(process.env.PERSONAL_VAULT_ADDRESS, vaultArtifact.abi, wallet);
  const pool = new ethers.Contract(process.env.COMMUNITY_POOL_ADDRESS, poolArtifact.abi, wallet);

  // ── Test 1: Create a savings goal ──
  console.log("\n1️⃣  Creating savings goal: Emergency Fund...");
  const deadline = Math.floor(Date.now() / 1000) + (180 * 24 * 60 * 60); // 180 days
  const lockPeriod = 30 * 24 * 60 * 60; // 30 days
  const targetAmount = ethers.parseUnits("500", 6); // 500 USDC

  const tx1 = await vault.createGoal(
    "Emergency Fund",
    targetAmount,
    deadline,
    lockPeriod
  );
  await tx1.wait();
  console.log("✅ Goal created! Tx:", tx1.hash);
  console.log("   🔍 https://testnet.arcscan.app/tx/" + tx1.hash);

  // ── Test 2: Read the goal back ──
  console.log("\n2️⃣  Reading goal from chain...");
  const goals = await vault.getUserGoals(wallet.address);
  const goal = goals[0];
  console.log("   Name:    ", goal.name);
  console.log("   Target:  ", ethers.formatUnits(goal.targetAmount, 6), "USDC");
  console.log("   Balance: ", ethers.formatUnits(goal.currentAmount, 6), "USDC");
  console.log("   Active:  ", goal.isActive);

  // ── Test 3: Create a community pool ──
  console.log("\n3️⃣  Creating community pool: Lagos Traders Ajo...");
  const contribution = ethers.parseUnits("10", 6); // 10 USDC per cycle
  const cycleDuration = 7 * 24 * 60 * 60; // 7 days
  const maxMembers = 5;

  const tx2 = await pool.createPool(
    "Lagos Traders Ajo",
    contribution,
    cycleDuration,
    maxMembers
  );
  await tx2.wait();
  console.log("✅ Pool created! Tx:", tx2.hash);
  console.log("   🔍 https://testnet.arcscan.app/tx/" + tx2.hash);

  // ── Test 4: Read pool back ──
  console.log("\n4️⃣  Reading pool from chain...");
  const poolData = await pool.getPool(0);
  console.log("   Name:         ", poolData.name);
  console.log("   Contribution: ", ethers.formatUnits(poolData.contributionAmount, 6), "USDC");
  console.log("   Members:      ", poolData.members.length.toString(), "/", poolData.maxMembers.toString());
  console.log("   Status:       ", poolData.status === 0n ? "Open" : "Active");

  console.log("\n🎉 All tests passed! SaveArc is working on Arc Testnet!");
  console.log("═══════════════════════════════════════════════════════");
}

main().catch((error) => {
  console.error("❌ Error:", error.message);
  process.exit(1);
});
