// SPDX-License-Identifier: MIT
pragma solidity ^0.8.13;

contract SecureBountyVault {
    bytes32 public answerHash;
    bool public solved;
    mapping(address => bytes32) public commitments;

    constructor(string memory _answer) payable {
        answerHash = keccak256(abi.encodePacked(_answer));
    }

    function commit(bytes32 _commitHash) external {
        commitments[msg.sender] = _commitHash;
    }

    function reveal(string memory _answer, uint256 _secret) external {
        require(!solved, "Already solved");

        bytes32 commitHash = keccak256(abi.encodePacked(_answer, _secret));
        require(commitments[msg.sender] == commitHash, "Invalid reveal");

        require(keccak256(abi.encodePacked(_answer)) == answerHash, "Wrong answer");

        solved = true;
        (bool success,) = msg.sender.call{value: address(this).balance}("");
        require(success, "Transfer failed");
    }
}
