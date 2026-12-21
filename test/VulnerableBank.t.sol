// SPDX-License-Identifier: MIT
pragma solidity ^0.8.13;

import "forge-std/Test.sol"; //brings in Foundry's testing toolkit. It gives us the vm helpers and console.log.
import {VulnerableBank} from "../src/vulnerable/VulnerableBank.sol";
import {Attacker} from "../src/vulnerable/Attacker.sol";

contract ReentrancyTest is
    Test //this is the test contract ( this is test means it inherits the toolkit without it vm.deal and consol.log wouldn't exist )
{
    VulnerableBank bank;
    Attacker attacker;

    function setUp() public {
        //Foundry runs this automatically before each test. It builds the stage.
        bank = new VulnerableBank(); // create a real bank
        attacker = new Attacker(address(bank)); //creats  a real attacker  and gives its constructor the bank's address

        // simulate two normal users depositing, so the bank has funds fake customers
        address user1 = address(0x1);
        address user2 = address(0x2);
        vm.deal(user1, 5 ether); //The two `vm.deal` lines give each fake customer 5 ETH of pretend money, because new addresses start with nothing.
        vm.deal(user2, 5 ether);

        vm.prank(user1); // means the very next call is made as if user1 sent it.
        bank.deposit{value: 5 ether}();
        vm.prank(user2); //means the very next call is made as if user2 sent it.
        bank.deposit{value: 5 ether}();
    }

    function testAttack() public {
        //anyfunction starts with test is run by fundary
        vm.deal(address(this), 1 ether);

        console.log("Bank balance before:", address(bank).balance);
        console.log("Attacker balance before:", address(attacker).balance);

        attacker.attack{value: 1 ether}();

        console.log("Bank balance after:", address(bank).balance);
        console.log("Attacker balance after:", address(attacker).balance);
    }
}
