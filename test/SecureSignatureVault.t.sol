// SPDX-License-Identifier: MIT
pragma solidity ^0.8.13;

import "forge-std/Test.sol";
import "@openzeppelin/contracts/utils/cryptography/MessageHashUtils.sol";
import {SecureSignatureVault} from "../src/secure/SecureSignatureVault.sol";

contract SecureSignatureVaultTest is Test {
    SecureSignatureVault vault;

    uint256 ownerPrivateKey = 0xA11CE;
    address ownerAddr;
    address bob = address(0x8);

    function setUp() public {
        ownerAddr = vm.addr(ownerPrivateKey);

        vm.prank(ownerAddr);
        vault = new SecureSignatureVault();

        vm.deal(ownerAddr, 10 ether);
        vm.prank(ownerAddr);
        vault.deposit{value: 10 ether}();
    }

    function testReplayBlocked() public {
        uint256 amount = 1 ether;

        bytes32 messageHash = keccak256(abi.encodePacked(bob, amount));
        bytes32 ethSignedMessageHash = MessageHashUtils.toEthSignedMessageHash(messageHash);

        (uint8 v, bytes32 r, bytes32 s) = vm.sign(ownerPrivateKey, ethSignedMessageHash);
        bytes memory signature = abi.encodePacked(r, s, v);

        console.log("Vault balance before:", address(vault).balance);
        console.log("Bob balance before:", bob.balance);

        // first withdraw:should succeed
        vm.prank(bob);
        vault.withdraw(bob, amount, signature);

        console.log("Vault balance after 1st withdraw:", address(vault).balance);
        console.log("Bob balance after 1st withdraw:", bob.balance);

        // second withdraw:should be blockedd
        vm.prank(bob);
        vm.expectRevert("Signature already used");
        vault.withdraw(bob, amount, signature);

        console.log("Vault balance after 2nd attempt:", address(vault).balance);
        console.log("Bob balance after 2nd attempt:", bob.balance);
    }
}
