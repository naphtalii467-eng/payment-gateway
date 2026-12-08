const { ethers } = require("hardhat");

async function main() {
  console.log("Deploying PaymentGateway...");

  const Factory = await ethers.getContractFactory("PaymentGateway");
  const contract = await Factory.deploy();
  await contract.deployed();

  console.log("PaymentGateway deployed to:", contract.address);
}

main().then(() => process.exit(0)).catch((error) => { console.error(error); process.exit(1); });
