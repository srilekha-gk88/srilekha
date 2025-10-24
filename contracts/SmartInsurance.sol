// SPDX-License-Identifier: MIT
pragma solidity ^0.8.17;

import "@openzeppelin/contracts/access/Ownable.sol";
import "@openzeppelin/contracts/security/ReentrancyGuard.sol";

contract SmartInsurance is Ownable, ReentrancyGuard {
    struct Policy {
        uint256 policyId;
        address policyholder;
        string policyType;
        uint256 coverageAmount;
        uint256 premium;
        uint256 startDate;
        uint256 endDate;
        bool isActive;
        uint256 claimsCount;
        uint256 totalClaimsPaid;
    }

    struct Claim {
        uint256 claimId;
        uint256 policyId;
        address claimant;
        string claimType;
        string description;
        uint256 claimAmount;
        ClaimStatus status;
        uint256 submissionDate;
        uint256 resolutionDate;
        address adjuster;
        string evidence;
    }

    struct InsurancePool {
        string poolType;
        uint256 totalPoolAmount;
        uint256 totalPolicies;
        uint256 totalClaims;
        uint256 poolFee;
        bool isActive;
    }

    enum ClaimStatus { Pending, UnderReview, Approved, Rejected, Paid }

    mapping(uint256 => Policy) public policies;
    mapping(uint256 => Claim) public claims;
    mapping(string => InsurancePool) public insurancePools;
    mapping(address => uint256[]) public userPolicies;
    mapping(address => uint256[]) public userClaims;
    
    uint256 public totalPolicies;
    uint256 public totalClaims;
    uint256 public totalPoolAmount;
    uint256 public defaultPoolFee;
    
    address[] public adjusters;
    string[] public poolTypes;
    uint256[] public policyList;
    uint256[] public claimList;
    
    event PolicyCreated(uint256 indexed policyId, address indexed policyholder, string policyType);
    event ClaimSubmitted(uint256 indexed claimId, address indexed claimant, uint256 policyId);
    event ClaimProcessed(uint256 indexed claimId, ClaimStatus status, uint256 amount);
    event InsurancePoolCreated(string indexed poolType, uint256 poolAmount);
    event PremiumPaid(uint256 indexed policyId, uint256 amount);
    event ClaimPaid(uint256 indexed claimId, address indexed claimant, uint256 amount);

    constructor(uint256 _defaultPoolFee) {
        defaultPoolFee = _defaultPoolFee;
    }

    function addAdjuster(address _adjuster) external onlyOwner {
        require(_adjuster != address(0), "Invalid adjuster address");
        adjusters.push(_adjuster);
    }

    function createInsurancePool(
        string memory _poolType,
        uint256 _initialAmount
    ) external onlyOwner {
        require(_initialAmount > 0, "Invalid pool amount");
        require(!insurancePools[_poolType].isActive, "Pool already exists");

        insurancePools[_poolType] = InsurancePool({
            poolType: _poolType,
            totalPoolAmount: _initialAmount,
            totalPolicies: 0,
            totalClaims: 0,
            poolFee: defaultPoolFee,
            isActive: true
        });

        poolTypes.push(_poolType);
        totalPoolAmount += _initialAmount;

        emit InsurancePoolCreated(_poolType, _initialAmount);
    }

    function purchasePolicy(
        string memory _policyType,
        uint256 _coverageAmount,
        uint256 _premium,
        uint256 _duration
    ) external payable nonReentrant {
        require(insurancePools[_policyType].isActive, "Insurance pool not active");
        require(_coverageAmount > 0, "Invalid coverage amount");
        require(_premium > 0, "Invalid premium");
        require(_duration > 0, "Invalid duration");
        require(msg.value >= _premium, "Insufficient premium payment");

        uint256 policyId = totalPolicies;
        policies[policyId] = Policy({
            policyId: policyId,
            policyholder: msg.sender,
            policyType: _policyType,
            coverageAmount: _coverageAmount,
            premium: _premium,
            startDate: block.timestamp,
            endDate: block.timestamp + _duration,
            isActive: true,
            claimsCount: 0,
            totalClaimsPaid: 0
        });

        userPolicies[msg.sender].push(policyId);
        policyList.push(policyId);
        totalPolicies++;

        insurancePools[_policyType].totalPolicies++;
        insurancePools[_policyType].totalPoolAmount += _premium;

        emit PolicyCreated(policyId, msg.sender, _policyType);
        emit PremiumPaid(policyId, _premium);
    }

    function submitClaim(
        uint256 _policyId,
        string memory _claimType,
        string memory _description,
        uint256 _claimAmount,
        string memory _evidence
    ) external {
        require(_policyId < totalPolicies, "Invalid policy ID");
        require(policies[_policyId].policyholder == msg.sender, "Not policyholder");
        require(policies[_policyId].isActive, "Policy not active");
        require(block.timestamp <= policies[_policyId].endDate, "Policy expired");
        require(_claimAmount > 0, "Invalid claim amount");
        require(_claimAmount <= policies[_policyId].coverageAmount, "Claim exceeds coverage");

        uint256 claimId = totalClaims;
        claims[claimId] = Claim({
            claimId: claimId,
            policyId: _policyId,
            claimant: msg.sender,
            claimType: _claimType,
            description: _description,
            claimAmount: _claimAmount,
            status: ClaimStatus.Pending,
            submissionDate: block.timestamp,
            resolutionDate: 0,
            adjuster: address(0),
            evidence: _evidence
        });

        userClaims[msg.sender].push(claimId);
        claimList.push(claimId);
        totalClaims++;

        policies[_policyId].claimsCount++;

        emit ClaimSubmitted(claimId, msg.sender, _policyId);
    }

    function processClaim(
        uint256 _claimId,
        ClaimStatus _status,
        uint256 _approvedAmount
    ) external {
        require(_claimId < totalClaims, "Invalid claim ID");
        require(claims[_claimId].status == ClaimStatus.Pending, "Claim already processed");
        require(isAdjuster(msg.sender), "Not authorized adjuster");
        require(_approvedAmount <= claims[_claimId].claimAmount, "Approved amount too high");

        Claim storage claim = claims[_claimId];
        Policy storage policy = policies[claim.policyId];

        claim.status = _status;
        claim.resolutionDate = block.timestamp;
        claim.adjuster = msg.sender;

        if (_status == ClaimStatus.Approved && _approvedAmount > 0) {
            // Check if pool has sufficient funds
            string memory poolType = policy.policyType;
            require(
                insurancePools[poolType].totalPoolAmount >= _approvedAmount,
                "Insufficient pool funds"
            );

            // Update pool
            insurancePools[poolType].totalPoolAmount -= _approvedAmount;
            insurancePools[poolType].totalClaims++;

            // Update policy
            policy.totalClaimsPaid += _approvedAmount;

            // Pay claim
            payable(claim.claimant).transfer(_approvedAmount);

            emit ClaimPaid(_claimId, claim.claimant, _approvedAmount);
        }

        emit ClaimProcessed(_claimId, _status, _approvedAmount);
    }

    function renewPolicy(uint256 _policyId, uint256 _duration) external payable {
        require(_policyId < totalPolicies, "Invalid policy ID");
        require(policies[_policyId].policyholder == msg.sender, "Not policyholder");
        require(policies[_policyId].isActive, "Policy not active");
        require(msg.value >= policies[_policyId].premium, "Insufficient premium payment");

        policies[_policyId].endDate = block.timestamp + _duration;
        policies[_policyId].premium = msg.value;

        string memory poolType = policies[_policyId].policyType;
        insurancePools[poolType].totalPoolAmount += msg.value;

        emit PremiumPaid(_policyId, msg.value);
    }

    function cancelPolicy(uint256 _policyId) external {
        require(_policyId < totalPolicies, "Invalid policy ID");
        require(policies[_policyId].policyholder == msg.sender, "Not policyholder");
        require(policies[_policyId].isActive, "Policy not active");

        policies[_policyId].isActive = false;
    }

    function addToPool(string memory _poolType) external payable onlyOwner {
        require(insurancePools[_poolType].isActive, "Pool not active");
        require(msg.value > 0, "Invalid amount");

        insurancePools[_poolType].totalPoolAmount += msg.value;
        totalPoolAmount += msg.value;
    }

    function getUserPolicies(address _user) external view returns (uint256[] memory) {
        return userPolicies[_user];
    }

    function getUserClaims(address _user) external view returns (uint256[] memory) {
        return userClaims[_user];
    }

    function getPolicy(uint256 _policyId) external view returns (Policy memory) {
        require(_policyId < totalPolicies, "Invalid policy ID");
        return policies[_policyId];
    }

    function getClaim(uint256 _claimId) external view returns (Claim memory) {
        require(_claimId < totalClaims, "Invalid claim ID");
        return claims[_claimId];
    }

    function getInsurancePool(string memory _poolType) external view returns (InsurancePool memory) {
        return insurancePools[_poolType];
    }

    function isAdjuster(address _address) public view returns (bool) {
        for (uint256 i = 0; i < adjusters.length; i++) {
            if (adjusters[i] == _address) {
                return true;
            }
        }
        return false;
    }

    function updatePoolFee(string memory _poolType, uint256 _newFee) external onlyOwner {
        require(insurancePools[_poolType].isActive, "Pool not active");
        insurancePools[_poolType].poolFee = _newFee;
    }

    function withdrawPoolFunds(string memory _poolType, uint256 _amount) external onlyOwner {
        require(insurancePools[_poolType].isActive, "Pool not active");
        require(_amount <= insurancePools[_poolType].totalPoolAmount, "Insufficient funds");

        insurancePools[_poolType].totalPoolAmount -= _amount;
        totalPoolAmount -= _amount;
        payable(owner()).transfer(_amount);
    }
}
