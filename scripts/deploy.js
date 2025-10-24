const hre = require("hardhat");

async function main() {
  console.log("Deploying SmartInsurance contract...");

  const SmartInsurance = await hre.ethers.getContractFactory("SmartInsurance");
  
  // Deploy with default pool fee
  const defaultPoolFee = 100; // 1%
  
  const smartInsurance = await SmartInsurance.deploy(
    defaultPoolFee
  );

  await smartInsurance.deployed();

  console.log("SmartInsurance deployed to:", smartInsurance.address);
  console.log("Default Pool Fee:", defaultPoolFee / 100, "%");
}

main()
  .then(() => process.exit(0))
  .catch((error) => {
    console.error(error);
    process.exit(1);
  });
