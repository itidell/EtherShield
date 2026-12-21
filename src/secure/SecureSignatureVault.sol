// SPDX-License-Identifier: MIT
pragma solidity ^0.8.13;

import "@openzeppelin/contracts/utils/cryptography/ECDSA.sol";
import "@openzeppelin/contracts/utils/cryptography/MessageHashUtils.sol";

contract SecureSignatureVault {
    address public owner;
    mapping(address => uint256) public balances;
    mapping(bytes32 => bool) public usedHashes;

    constructor() {
        owner = msg.sender;
    }

    function deposit() external payable {
        balances[msg.sender] += msg.value;
    }

    function withdraw(address to, uint256 amount, bytes memory signature) external {
        bytes32 messageHash = keccak256(abi.encodePacked(to, amount));
        bytes32 ethSignedMessageHash = MessageHashUtils.toEthSignedMessageHash(messageHash);

        address signer = ECDSA.recover(ethSignedMessageHash, signature);
        require(signer == owner, "Invalid signature");

        require(!usedHashes[ethSignedMessageHash], "Signature already used");
        usedHashes[ethSignedMessageHash] = true;

        (bool success,) = to.call{value: amount}("");
        require(success, "Transfer failed");
    }
}
