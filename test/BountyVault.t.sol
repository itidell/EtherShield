// SPDX-License-Identifier: MIT
pragma solidity ^0.8.13;

import "forge-std/Test.sol";
import {BountyVault} from "../src/vulnerable/BountyVault.sol";

contract BountyVaultTest is Test {
    BountyVault vault;
    address alice = address(0x1);
    address bot = address(0x2);

    function setUp() public {
        vault = new BountyVault{value: 5 ether}("blockchain123");
    }

    function testFrontRun() public {
        console.log("Vault balance before:", address(vault).balance);
        console.log("Alice balance before:", alice.balance);
        console.log("Bot balance before:", bot.balance);

        vm.prank(bot);
        vault.submitAnswer("blockchain123");

        console.log("Vault balance after bot's submission:", address(vault).balance);
        console.log("Bot balance after:", bot.balance);

        vm.prank(alice);
        vm.expectRevert("Already solved");
        vault.submitAnswer("blockchain123");

        console.log("Alice balance after (should be unchanged):", alice.balance);
    }
}
