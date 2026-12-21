// SPDX-License-Identifier: MIT
pragma solidity ^0.8.13;

contract BountyVault {
    bytes32 public answerHash;
    bool public solved;

    constructor(string memory _answer) payable {
        answerHash = keccak256(abi.encodePacked(_answer));
    }

    function submitAnswer(string memory _guess) external {
        require(!solved, "Already solved");
        require(keccak256(abi.encodePacked(_guess)) == answerHash, "Wrong answer");

        solved = true;
        (bool success,) = msg.sender.call{value: address(this).balance}("");
        require(success, "Transfer failed");
    }
}
