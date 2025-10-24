const { expect } = require("chai");
const { ethers } = require("hardhat");

describe("SmartInsurance", function () {
  let insurance;
  let owner;
  let adjuster1;
  let policyholder1;

  beforeEach(async function () {
    [owner, adjuster1, policyholder1] = await ethers.getSigners();

    const SmartInsurance = await ethers.getContractFactory("SmartInsurance");
    insurance = await SmartInsurance.deploy(100); // 1% pool fee
    await insurance.deployed();
  });

  describe("Pool Management", function () {
    it("Should create insurance pool", async function () {
      const initialAmount = ethers.utils.parseEther("1000");
      
      await expect(
        insurance.connect(owner).createInsurancePool(
          "Auto Insurance",
          initialAmount
        )
      )
        .to.emit(insurance, "InsurancePoolCreated")
        .withArgs("Auto Insurance", initialAmount);

      const pool = await insurance.insurancePools("Auto Insurance");
      expect(pool.poolType).to.equal("Auto Insurance");
      expect(pool.totalPoolAmount).to.equal(initialAmount);
    });
  });

  describe("Policy Management", function () {
    beforeEach(async function () {
      const initialAmount = ethers.utils.parseEther("1000");
      await insurance.connect(owner).createInsurancePool(
        "Auto Insurance",
        initialAmount
      );
    });

    it("Should purchase policy", async function () {
      const premium = ethers.utils.parseEther("0.1");
      const coverageAmount = ethers.utils.parseEther("10");
      const duration = 365 * 24 * 60 * 60; // 1 year
      
      await expect(
        insurance.connect(policyholder1).purchasePolicy(
          "Auto Insurance",
          coverageAmount,
          premium,
          duration,
          { value: premium }
        )
      )
        .to.emit(insurance, "PolicyCreated")
        .withArgs(0, policyholder1.address, "Auto Insurance");

      const policy = await insurance.policies(0);
      expect(policy.policyholder).to.equal(policyholder1.address);
      expect(policy.policyType).to.equal("Auto Insurance");
    });
  });

  describe("Claims Management", function () {
    beforeEach(async function () {
      const initialAmount = ethers.utils.parseEther("1000");
      await insurance.connect(owner).createInsurancePool(
        "Auto Insurance",
        initialAmount
      );
      
      const premium = ethers.utils.parseEther("0.1");
      const coverageAmount = ethers.utils.parseEther("10");
      const duration = 365 * 24 * 60 * 60;
      
      await insurance.connect(policyholder1).purchasePolicy(
        "Auto Insurance",
        coverageAmount,
        premium,
        duration,
        { value: premium }
      );
    });

    it("Should submit claim", async function () {
      const claimAmount = ethers.utils.parseEther("5");
      
      await expect(
        insurance.connect(policyholder1).submitClaim(
          0,
          "Accident",
          "Car accident on highway",
          claimAmount,
          "Police report and photos"
        )
      )
        .to.emit(insurance, "ClaimSubmitted")
        .withArgs(0, policyholder1.address, 0);

      const claim = await insurance.claims(0);
      expect(claim.claimant).to.equal(policyholder1.address);
      expect(claim.claimAmount).to.equal(claimAmount);
    });
  });
});
