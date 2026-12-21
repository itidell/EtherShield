// SPDX-License-Identifier: MIT
pragma solidity ^0.8.13;

contract MaliciousBidder {
    // No receive() or fallback() function at all —
    // this contract simply cannot accept plain ETH transfers
}
