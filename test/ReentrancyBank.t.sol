// SPDX-License-Identifier: MIT
pragma solidity ^0.8.26;

import "../src/labs/ReentrancyBank.sol";

interface Vm {
    function deal(address who, uint256 newBalance) external;
}

contract ReentrancyBankTest {
    Vm private constant vm = Vm(address(uint160(uint256(keccak256("hevm cheat code")))));

    function testExploitDrainsVulnerableBank() public {
        vm.deal(address(this), 100 ether);

        VulnerableBank bank = new VulnerableBank();
        bank.deposit{value: 10 ether}();

        ReentrancyAttacker attacker = new ReentrancyAttacker(IBank(address(bank)));
        attacker.attack{value: 1 ether}();

        require(address(bank).balance == 0, "bank should be drained");
        require(address(attacker).balance == 11 ether, "attacker should receive pool");
        require(attacker.reentryCount() > 1, "should reenter more than once");
    }

    function testSafeBankBlocksSameAttack() public {
        vm.deal(address(this), 100 ether);

        SafeBank bank = new SafeBank();
        bank.deposit{value: 10 ether}();

        ReentrancyAttacker attacker = new ReentrancyAttacker(IBank(address(bank)));
        (bool ok,) = address(attacker).call{value: 1 ether}(abi.encodeWithSignature("attack()"));

        require(!ok, "attack should revert against safe bank");
        require(address(bank).balance == 10 ether, "safe bank keeps initial pool");
        require(address(attacker).balance == 0, "attacker should not profit");
    }

    receive() external payable {}
}

