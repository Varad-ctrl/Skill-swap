const hre = require("hardhat");
const fs = require('fs');
const path = require('path');

async function main() {
  console.log("Deploying SkillChain contract...");
  const SkillChain = await hre.ethers.getContractFactory("SkillChain");
  const skillChain = await SkillChain.deploy();
  await skillChain.waitForDeployment();

  const contractAddress = await skillChain.getAddress();
  console.log(`SkillChain contract deployed to: ${contractAddress}`);

  // --- Export the contract's address and ABI for the frontend ---
  
  // Correctly resolve the path to the frontend directory
  // __dirname will be /your/path/to/SKILL_CHAIN_SECOND/backend/scripts
  // We go up two levels to SKILL_CHAIN_SECOND, then into frontend/src/contracts
  const contractsDir = path.resolve(__dirname, "../../frontend/src/contracts");

  // Create the directory if it doesn't exist
  if (!fs.existsSync(contractsDir)) {
      fs.mkdirSync(contractsDir, { recursive: true });
  }

  // Write the contract's address to a JSON file
  fs.writeFileSync(
    path.join(contractsDir, "contract-address.json"),
    JSON.stringify({ address: contractAddress }, undefined, 2)
  );

  // Get the full contract artifact (which includes the ABI)
  const contractArtifact = hre.artifacts.readArtifactSync("SkillChain");

  // Write the full artifact (including ABI) to another JSON file in the same directory
  fs.writeFileSync(
    path.join(contractsDir, "SkillChain.json"),
    JSON.stringify(contractArtifact, null, 2)
  );
  
  console.log(`Contract address and ABI have been exported to: ${contractsDir}`);
}

main().catch((error) => {
  console.error(error);
  process.exitCode = 1;
});
