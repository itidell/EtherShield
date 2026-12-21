// SPDX-License-Identifier: MIT
pragma solidity ^0.8.13;

import "forge-std/Test.sol";
import {SecureBountyVault} from "../src/secure/SecureBountyVault.sol";

contract SecureBountyVaultTest is Test {
    SecureBountyVault vault;
    address alice = address(0x1);
    address bot = address(0x2);

    function setUp() public {
        vault = new SecureBountyVault{value: 5 ether}("blockchain123");
    }

    function testFrontRunBlocked() public {
        uint256 secret = 42;
        bytes32 commitHash = keccak256(abi.encodePacked("blockchain123", secret));

        vm.prank(alice);
        vault.commit(commitHash);

        console.log("Vault balance before:", address(vault).balance);
        console.log("Bot balance before:", bot.balance);
        console.log("Alice balance before:", alice.balance);

        vm.prank(bot);
        vm.expectRevert("Invalid reveal");
        vault.reveal("blockchain123", secret);

        console.log("Vault balance after bot's attempt:", address(vault).balance);
        console.log("Bot balance after:", bot.balance);

        vm.prank(alice);
        vault.reveal("blockchain123", secret);

        console.log("Vault balance after Alice's reveal:", address(vault).balance);
        console.log("Alice balance after:", alice.balance);
    }
}
