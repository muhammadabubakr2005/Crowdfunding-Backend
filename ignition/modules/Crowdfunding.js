const { buildModule } = require("@nomicfoundation/hardhat-ignition/modules");

module.exports = buildModule("CrowdfundingModule", (m) => {
  // Deploy KYCRegistry first — it has no constructor arguments
  const kycRegistry = m.contract("KYCRegistry_Abubakar");

  // Deploy Crowdfunding, passing the KYC registry address as constructor argument
  const crowdfunding = m.contract("Crowdfunding_Abubakar", [kycRegistry]);

  return { kycRegistry, crowdfunding };
});
