// SPDX-License-Identifier: MIT
pragma solidity ^0.8.13;

contract SecureTxOriginVault {
    address public owner;
    mapping(address => uint256) public balances;

    constructor() {
        owner = msg.sender;
    }

    function deposit() external payable {
        balances[msg.sender] += msg.value;
    }

    function withdrawAll() external {
        require(msg.sender == owner, "Not the owner");
        uint256 amount = address(this).balance;
        (bool success,) = msg.sender.call{value: amount}("");
        require(success, "Transfer failed");
    }
}
