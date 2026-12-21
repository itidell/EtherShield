// SPDX-License-Identifier: MIT
pragma solidity ^0.8.13;

import "forge-std/Test.sol";
import {SecureTxOriginVault} from "../src/secure/SecureTxOriginVault.sol";
import {RewardScam} from "../src/vulnerable/RewardScam.sol";

contract SecureTxOriginVaultTest is Test {
    SecureTxOriginVault vault;
    RewardScam scam;
    address sarah = address(0x5);

    function setUp() public {
        vm.prank(sarah, sarah);
        vault = new SecureTxOriginVault();

        scam = new RewardScam(address(vault));

        address depositor = address(0x1);
        vm.deal(depositor, 5 ether);
        vm.prank(depositor);
        vault.deposit{value: 5 ether}();
    }

    function testAttack() public {
        console.log("Vault balance before:", address(vault).balance);
        console.log("Scam contract balance before:", address(scam).balance);
        console.log("Sarah balance before:", sarah.balance);

        vm.prank(sarah, sarah);
        vm.expectRevert("Not the owner");
        scam.claimReward();

        console.log("Vault balance after:", address(vault).balance);
        console.log("Scam contract balance after:", address(scam).balance);
        console.log("Sarah balance after:", sarah.balance);
    }
}
