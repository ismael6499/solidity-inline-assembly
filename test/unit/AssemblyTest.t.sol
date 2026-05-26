// SPDX-License-Identifier: MIT
pragma solidity 0.8.26;

/// ====================================================================
/// TO RUN THESE TESTS:
///   forge test -vvv
/// ====================================================================

import "forge-std/Test.sol";
import {AssemblyBasics} from "../../src/AssemblyBasics.sol";
import {AssemblyUtils} from "../../src/AssemblyUtils.sol";
import {AssemblyErrors} from "../../src/AssemblyErrors.sol";

contract RevertingReceiver {
    receive() external payable {
        revert("I reject ETH");
    }
}

contract AssemblyTest is Test {
    AssemblyBasics public basics;
    AssemblyUtils public utils;
    AssemblyErrors public errors;

    function setUp() public {
        basics = new AssemblyBasics();
        utils = new AssemblyUtils();
        errors = new AssemblyErrors();
    }

    // ═══════════════════════════════════════════════════════════════════════
    // SECTION 1: Storage Operations (sstore / sload)
    // ═══════════════════════════════════════════════════════════════════════

    function test_storeAndLoad() public {
        basics.store(0, 42);
        uint256 value = basics.load(0);
        assertEq(value, 42, "Should read back stored value");
    }

    function test_storeDifferentSlots() public {
        basics.store(1, 100);
        basics.store(2, 200);
        basics.store(3, 300);

        assertEq(basics.load(1), 100, "Slot 1 should be 100");
        assertEq(basics.load(2), 200, "Slot 2 should be 200");
        assertEq(basics.load(3), 300, "Slot 3 should be 300");
    }

    function test_storeOverwrite() public {
        basics.store(5, 111);
        assertEq(basics.load(5), 111);

        basics.store(5, 999);
        assertEq(basics.load(5), 999, "Should overwrite previous value");
    }

    // ═══════════════════════════════════════════════════════════════════════
    // SECTION 2: Arithmetic
    // ═══════════════════════════════════════════════════════════════════════

    function test_addSubMul() public view {
        assertEq(basics.assemblyAdd(10, 20), 30, "10 + 20 = 30");
        assertEq(basics.assemblySub(50, 20), 30, "50 - 20 = 30");
        assertEq(basics.assemblyMul(6, 7), 42, "6 * 7 = 42");
    }

    function test_divAndMod() public view {
        assertEq(basics.assemblyDiv(100, 3), 33, "100 / 3 = 33 (integer division)");
        assertEq(basics.assemblyMod(100, 3), 1, "100 % 3 = 1");

        assertEq(basics.assemblyDiv(100, 0), 0, "Division by zero returns 0");
        assertEq(basics.assemblyMod(100, 0), 0, "Modulo by zero returns 0");
    }

    function test_arithmeticWithZero() public view {
        assertEq(basics.assemblyAdd(0, 0), 0, "0 + 0 = 0");
        assertEq(basics.assemblyMul(999, 0), 0, "999 * 0 = 0");
        assertEq(basics.assemblySub(0, 0), 0, "0 - 0 = 0");
    }

    // ═══════════════════════════════════════════════════════════════════════
    // SECTION 3: Bitwise Operations
    // ═══════════════════════════════════════════════════════════════════════

    function test_andOrXor() public view {
        assertEq(basics.bitwiseAnd(0xFF, 0x0F), 0x0F, "AND masks bits");
        assertEq(basics.bitwiseOr(0xF0, 0x0F), 0xFF, "OR combines bits");
        assertEq(basics.bitwiseXor(0xFF, 0x0F), 0xF0, "XOR flips bits");
    }

    function test_shifts() public view {
        assertEq(basics.shiftLeft(1, 8), 256, "1 << 8 = 256");
        assertEq(basics.shiftRight(256, 4), 16, "256 >> 4 = 16");
        assertEq(basics.shiftLeft(5, 3), 40, "5 << 3 = 5 * 8 = 40");
    }

    function test_bitwiseNot() public view {
        assertEq(basics.bitwiseNot(0), type(uint256).max, "NOT(0) = max uint256");
        assertEq(basics.bitwiseNot(type(uint256).max), 0, "NOT(max) = 0");
    }

    // ═══════════════════════════════════════════════════════════════════════
    // SECTION 4: Comparisons and Memory
    // ═══════════════════════════════════════════════════════════════════════

    function test_isZero() public view {
        assertTrue(basics.isZero(0), "0 is zero");
        assertFalse(basics.isZero(1), "1 is not zero");
        assertFalse(basics.isZero(type(uint256).max), "max is not zero");
    }

    function test_comparisons() public view {
        assertTrue(basics.lessThan(5, 10), "5 < 10");
        assertFalse(basics.lessThan(10, 5), "10 is not < 5");

        assertTrue(basics.greaterThan(10, 5), "10 > 5");
        assertFalse(basics.greaterThan(5, 10), "5 is not > 10");

        assertTrue(basics.equalTo(42, 42), "42 == 42");
        assertFalse(basics.equalTo(42, 43), "42 != 43");
    }

    function test_writeAndReadMemory() public view {
        uint256 result = basics.writeToMemory(0x80, 12345);
        assertEq(result, 12345, "Should read back written value");
    }

    function test_readFromMemory() public view {
        // Read uninitialized memory (should be 0)
        assertEq(basics.readFromMemory(0xE0), 0, "Uninitialized memory should be 0");
    }

    // ═══════════════════════════════════════════════════════════════════════
    // SECTION 5: Practical Utilities
    // ═══════════════════════════════════════════════════════════════════════

    function test_getBalance() public {
        address target = makeAddr("rich");
        deal(target, 5 ether);

        uint256 bal = utils.getBalance(target);
        assertEq(bal, 5 ether, "Balance should be 5 ETH");
    }

    function test_getCodeSize() public {
        address target = makeAddr("some_eoa");
        assertEq(utils.getCodeSize(target), 0, "EOA code size should be 0");
        assertGt(utils.getCodeSize(address(utils)), 0, "Contract code size should be > 0");
    }

    function test_isContract() public {
        assertTrue(utils.isContract(address(basics)), "Deployed contract should be detected");
        assertTrue(utils.isContract(address(utils)), "Utils should be detected as contract");

        address eoa = makeAddr("eoa");
        assertFalse(utils.isContract(eoa), "EOA should not be a contract");
    }

    function test_getCallerAndOrigin() public {
        (address msgSender, address txOrigin) = utils.getCallerAndOrigin();
        assertEq(msgSender, address(this), "Caller should be this contract");
        assertEq(txOrigin, tx.origin, "Origin should match tx.origin");
    }

    function test_efficientHash() public view {
        bytes32 assemblyHash = utils.efficientHash(42, 99);
        bytes32 solidityHash = keccak256(abi.encodePacked(uint256(42), uint256(99)));

        assertEq(assemblyHash, solidityHash, "Assembly and Solidity hash should match");
    }

    function test_packAndUnpack() public view {
        uint128 a = 12345;
        uint128 b = 67890;

        uint256 packed = utils.packTwo128(a, b);

        (uint128 unpackedA, uint128 unpackedB) = utils.unpackTwo128(packed);

        assertEq(unpackedA, a, "Unpacked a should match");
        assertEq(unpackedB, b, "Unpacked b should match");
    }

    // ═══════════════════════════════════════════════════════════════════════
    // SECTION 6: Error Handling and Safe Math
    // ═══════════════════════════════════════════════════════════════════════

    function test_revertWithMessage() public {
        // Should revert with "Assembly error"
        vm.expectRevert("Assembly error");
        errors.revertWithMessage();
    }

    function test_safeAddOverflowReverts() public {
        uint256 result = errors.safeAdd(100, 200);
        assertEq(result, 300, "100 + 200 = 300");

        vm.expectRevert(AssemblyErrors.Overflow.selector);
        errors.safeAdd(type(uint256).max, 1);
    }

    function test_safeMulOverflowReverts() public {
        uint256 result = errors.safeMul(10, 20);
        assertEq(result, 200, "10 * 20 = 200");

        assertEq(errors.safeMul(0, 999), 0, "0 * 999 = 0");

        vm.expectRevert(AssemblyErrors.Overflow.selector);
        errors.safeMul(type(uint256).max, 2);
    }

    function test_requireInAssembly() public {
        errors.requireInAssembly(true);

        vm.expectRevert(AssemblyErrors.ConditionFailed.selector);
        errors.requireInAssembly(false);
    }

    function test_safeSub() public view {
        uint256 result = errors.safeSub(100, 40);
        assertEq(result, 60, "100 - 40 = 60");

        uint256 edge = errors.safeSub(50, 50);
        assertEq(edge, 0, "50 - 50 = 0");
    }

    function test_safeSubUnderflowReverts() public {
        vm.expectRevert(AssemblyErrors.Underflow.selector);
        errors.safeSub(40, 100);
    }

    function test_safeTransferETH() public {
        address payable receiver = payable(makeAddr("receiver"));
        deal(address(this), 10 ether);

        uint256 balanceBefore = receiver.balance;
        utils.safeTransferETH{value: 1 ether}(receiver, 1 ether);
        uint256 balanceAfter = receiver.balance;

        assertEq(balanceAfter - balanceBefore, 1 ether, "Receiver should have received 1 ETH");
    }

    function test_safeTransferETHFailedReverts() public {
        RevertingReceiver receiver = new RevertingReceiver();
        deal(address(this), 10 ether);

        vm.expectRevert(AssemblyUtils.TransferFailed.selector);
        utils.safeTransferETH{value: 1 ether}(payable(address(receiver)), 1 ether);
    }

    // ═══════════════════════════════════════════════════════════════════════
    // SECTION 7: Fuzz Tests
    // ═══════════════════════════════════════════════════════════════════════

    function testFuzz_safeAdd(uint256 a, uint256 b) public {
        // Bound inputs to prevent overflow
        if (a > type(uint256).max - b) {
            vm.expectRevert(AssemblyErrors.Overflow.selector);
            errors.safeAdd(a, b);
        } else {
            uint256 result = errors.safeAdd(a, b);
            assertEq(result, a + b, "Fuzz add should match");
        }
    }

    function testFuzz_safeSub(uint256 a, uint256 b) public {
        if (b > a) {
            vm.expectRevert(AssemblyErrors.Underflow.selector);
            errors.safeSub(a, b);
        } else {
            uint256 result = errors.safeSub(a, b);
            assertEq(result, a - b, "Fuzz sub should match");
        }
    }

    function testFuzz_packAndUnpack(uint128 a, uint128 b) public view {
        uint256 packed = utils.packTwo128(a, b);
        (uint128 unpackedA, uint128 unpackedB) = utils.unpackTwo128(packed);

        assertEq(unpackedA, a, "Fuzz unpacked a should match");
        assertEq(unpackedB, b, "Fuzz unpacked b should match");
    }

    // Necessary to receive ETH for transfers
    receive() external payable {}
}
