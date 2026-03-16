// SPDX-License-Identifier: MIT
pragma solidity ^0.8.28;

contract KYCRegistry_Abubakar {
    address public admin;

    enum KYCStatus { None, Pending, Approved, Rejected }

    struct KYCRequest {
        string name;
        string cnic;
        KYCStatus status;
    }

    mapping(address => KYCRequest) private kycRequests;

    event KYCSubmitted(address indexed user, string name, string cnic);
    event KYCApproved(address indexed user);
    event KYCRejected(address indexed user);

    modifier onlyAdmin() {
        require(msg.sender == admin, "KYCRegistry: caller is not admin");
        _;
    }

    constructor() {
        admin = msg.sender;
    }

    function submitKYC(string calldata name, string calldata cnic) external {
        require(bytes(name).length > 0, "KYCRegistry: name cannot be empty");
        require(bytes(cnic).length > 0, "KYCRegistry: CNIC cannot be empty");
        KYCStatus current = kycRequests[msg.sender].status;
        require(current != KYCStatus.Approved, "KYCRegistry: already approved");
        require(current != KYCStatus.Pending, "KYCRegistry: request already pending");

        kycRequests[msg.sender] = KYCRequest({
            name: name,
            cnic: cnic,
            status: KYCStatus.Pending
        });

        emit KYCSubmitted(msg.sender, name, cnic);
    }

    function approveKYC(address user) external onlyAdmin {
        require(kycRequests[user].status == KYCStatus.Pending, "KYCRegistry: no pending request");

        kycRequests[user].status = KYCStatus.Approved;

        emit KYCApproved(user);
    }

    function rejectKYC(address user) external onlyAdmin {
        require(kycRequests[user].status == KYCStatus.Pending, "KYCRegistry: no pending request");

        kycRequests[user].status = KYCStatus.Rejected;

        emit KYCRejected(user);
    }

    function isVerified(address user) external view returns (bool) {
        return kycRequests[user].status == KYCStatus.Approved;
    }

    function getKYCStatus(address user) external view returns (KYCStatus) {
        return kycRequests[user].status;
    }
}
