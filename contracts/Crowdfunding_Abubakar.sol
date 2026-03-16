// SPDX-License-Identifier: MIT
pragma solidity ^0.8.28;

import "./KYCRegistry_Abubakar.sol";

contract Crowdfunding_Abubakar {
    KYCRegistry_Abubakar public kycRegistry;

    struct Campaign {
        string title;
        string description;
        uint256 goal;
        uint256 amountRaised;
        address payable creator;
        bool completed;
        bool withdrawn;
    }

    Campaign[] private campaigns;

    event CampaignCreated(uint256 indexed campaignId, address indexed creator, string title, uint256 goal);
    event ContributionReceived(uint256 indexed campaignId, address indexed contributor, uint256 amount);
    event FundsWithdrawn(uint256 indexed campaignId, address indexed creator, uint256 amount);

    constructor(address kycRegistryAddress) {
        require(kycRegistryAddress != address(0), "Crowdfunding: invalid KYC registry address");
        kycRegistry = KYCRegistry_Abubakar(kycRegistryAddress);
    }

    function createCampaign(
        string calldata title,
        string calldata description,
        uint256 goal
    ) external {
        require(kycRegistry.isVerified(msg.sender), "Crowdfunding: creator must be KYC verified");
        require(bytes(title).length > 0, "Crowdfunding: title cannot be empty");
        require(goal > 0, "Crowdfunding: goal must be greater than zero");

        uint256 campaignId = campaigns.length;
        campaigns.push(Campaign({
            title: title,
            description: description,
            goal: goal,
            amountRaised: 0,
            creator: payable(msg.sender),
            completed: false,
            withdrawn: false
        }));

        emit CampaignCreated(campaignId, msg.sender, title, goal);
    }

    function contribute(uint256 campaignId) external payable {
        require(campaignId < campaigns.length, "Crowdfunding: campaign does not exist");
        Campaign storage campaign = campaigns[campaignId];
        require(!campaign.completed, "Crowdfunding: campaign already completed");
        require(msg.value > 0, "Crowdfunding: contribution must be greater than zero");

        campaign.amountRaised += msg.value;

        emit ContributionReceived(campaignId, msg.sender, msg.value);

        if (campaign.amountRaised >= campaign.goal) {
            campaign.completed = true;
        }
    }

    function withdrawFunds(uint256 campaignId) external {
        require(campaignId < campaigns.length, "Crowdfunding: campaign does not exist");
        Campaign storage campaign = campaigns[campaignId];
        require(msg.sender == campaign.creator, "Crowdfunding: only creator can withdraw");
        require(campaign.completed, "Crowdfunding: funding goal not yet reached");
        require(!campaign.withdrawn, "Crowdfunding: funds already withdrawn");

        campaign.withdrawn = true;
        uint256 amount = campaign.amountRaised;

        (bool success, ) = campaign.creator.call{value: amount}("");
        require(success, "Crowdfunding: transfer failed");

        emit FundsWithdrawn(campaignId, campaign.creator, amount);
    }

    function getCampaigns() external view returns (Campaign[] memory) {
        return campaigns;
    }

    function getCampaign(uint256 campaignId) external view returns (Campaign memory) {
        require(campaignId < campaigns.length, "Crowdfunding: campaign does not exist");
        return campaigns[campaignId];
    }

    function getCampaignCount() external view returns (uint256) {
        return campaigns.length;
    }
}
