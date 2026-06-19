# ReentrancyBank Report

## Summary

`VulnerableBank.withdrawAll()` sends ETH to `msg.sender` before resetting the caller's recorded balance. A malicious receiver can reenter `withdrawAll()` while the old balance is still visible and drain ETH funded by other depositors.

## Impact

An attacker who deposits a small seed amount can withdraw repeatedly until the contract balance is empty.

In the test case:

- the bank starts with `10 ether` from an honest depositor
- the attacker deposits `1 ether`
- the attacker receives `11 ether`
- the vulnerable bank ends with `0 ether`

## Root Cause

The vulnerable implementation violates checks-effects-interactions:

```solidity
(bool ok,) = msg.sender.call{value: amount}("");
require(ok, "transfer failed");
balances[msg.sender] = 0;
```

The external call gives control to the receiver before the internal balance is updated.

## Proof Of Concept

Run:

```bash
forge test -vv --match-test testExploitDrainsVulnerableBank
```

The attacker contract's `receive()` hook repeatedly calls `withdrawAll()` while its balance is still nonzero in the bank ledger.

## Fix

Move the state update before the external call:

```solidity
balances[msg.sender] = 0;
(bool ok,) = msg.sender.call{value: amount}("");
require(ok, "transfer failed");
```

The regression test `testSafeBankBlocksSameAttack()` confirms the same attacker cannot drain the patched bank.

## Notes

This is a minimal teaching lab. Real systems should also consider pull-payment patterns, reentrancy guards, asset accounting invariants, and integration-specific edge cases.

