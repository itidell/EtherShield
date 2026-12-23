// SPDX-License-Identifier: MIT
pragma solidity ^0.8.13;

import "forge-std/Test.sol";
import {SecureBank} from "../src/secure/SecureBank.sol";

contract SecureBankHandler is Test {
    SecureBank public bank;
    address[] public users;

    constructor(SecureBank _bank) {
        bank = _bank;
        users.push(address(0x1));
        users.push(address(0x2));
        users.push(address(0x3));
    }

    function deposit(uint256 userSeed, uint256 amount) external {
        address user = users[userSeed % users.length];
        amount = bound(amount, 0, 10 ether);

        vm.deal(user, amount);
        vm.prank(user);
        bank.deposit{value: amount}();
    }

    function withdraw(uint256 userSeed, uint256 amount) external {
        address user = users[userSeed % users.length];
        uint256 userBalance = bank.balances(user);
        amount = bound(amount, 0, userBalance);

        if (amount == 0) return;

        vm.prank(user);
        bank.withdraw(amount);
    }
}

contract SecureBankInvariantTest is Test {
    SecureBank bank;
    SecureBankHandler handler;

    function setUp() public {
        bank = new SecureBank();
        handler = new SecureBankHandler(bank);
        targetContract(address(handler));
    }

    function invariant_BankBalanceCoversAllDeposits() public view {
        uint256 total = bank.balances(address(0x1)) + bank.balances(address(0x2)) + bank.balances(address(0x3));

        assertGe(address(bank).balance, total);
    }
}
