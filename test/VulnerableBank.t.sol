// SPDX-License-Identifier: MIT
pragma solidity ^0.8.13;
import "forge-std/Test.sol";
import {VulnerableBank} from "../src/vulnerable/VulnerableBank.sol";
import {Attacker} from "../src/vulnerable/Attacker.sol";

contract ReentrancyTest is Test {
    VulnerableBank bank;
    Attacker attacker;

    function setUp() public {
        bank = new VulnerableBank();
        attacker = new Attacker(address(bank));

        // simulate two normal users depositing, so the bank has funds
        address user1 = address(0x1);
        address user2 = address(0x2);
        vm.deal(user1, 5 ether);
        vm.deal(user2, 5 ether);

        vm.prank(user1);
        bank.deposit{value: 5 ether}();
        vm.prank(user2);
        bank.deposit{value: 5 ether}();
    }

    function testAttack() public {
        vm.deal(address(this), 1 ether);

        console.log("Bank balance before:", address(bank).balance);
        console.log("Attacker balance before:", address(attacker).balance);

        attacker.attack{value: 1 ether}();

        console.log("Bank balance after:", address(bank).balance);
        console.log("Attacker balance after:", address(attacker).balance);
    }
}
