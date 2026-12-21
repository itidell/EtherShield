// SPDX-License-Identifier: MIT
pragma solidity ^0.8.13;

import "forge-std/Test.sol";
import {SecureDosAuction} from "../src/secure/SecureDosAuction.sol";
import {MaliciousBidder} from "../src/vulnerable/MaliciousBidder.sol";

contract SecureDosAuctionTest is Test {
    SecureDosAuction auction;
    MaliciousBidder attacker;

    function setUp() public {
        auction = new SecureDosAuction();
        attacker = new MaliciousBidder();
    }

    function testBidStillWorksAfterMaliciousBidder() public {
        // The malicious contract becomes the highest bidder
        vm.deal(address(attacker), 1 ether);
        vm.prank(address(attacker));
        auction.bid{value: 1 ether}();

        console.log("Highest bidder is attacker:", auction.highestBidder() == address(attacker));

        // Bob outbids them, this should now succeed
        address bob = address(0x1);
        vm.deal(bob, 2 ether);
        vm.prank(bob);
        auction.bid{value: 2 ether}();

        console.log("Highest bidder is now Bob:", auction.highestBidder() == bob);
        console.log("Highest bid:", auction.highestBid());

        // The attacker's refund is sitting in pendingReturns, waiting
        console.log("Attacker's pending refund:", auction.pendingReturns(address(attacker)));
    }
}
