// SPDX-License-Identifier: UNLICENSED
pragma solidity 0.8.30;

import {Test, console} from "forge-std/Test.sol";
import {KipuBankV3} from "../src/KipuBankV3.sol";
import {IERC20} from "@openzeppelin/contracts/token/ERC20/IERC20.sol";

// Mock USDC Token
contract MockUSDC is IERC20 {
    mapping(address => uint256) private _balances;
    mapping(address => mapping(address => uint256)) private _allowances;
    uint256 private _totalSupply;

    function mint(address to, uint256 amount) external {
        _balances[to] += amount;
        _totalSupply += amount;
    }

    function totalSupply() external view returns (uint256) {
        return _totalSupply;
    }

    function balanceOf(address account) external view returns (uint256) {
        return _balances[account];
    }

    function transfer(address to, uint256 amount) external returns (bool) {
        _balances[msg.sender] -= amount;
        _balances[to] += amount;
        return true;
    }

    function allowance(address owner, address spender) external view returns (uint256) {
        return _allowances[owner][spender];
    }

    function approve(address spender, uint256 amount) external returns (bool) {
        _allowances[msg.sender][spender] = amount;
        return true;
    }

    function transferFrom(address from, address to, uint256 amount) external returns (bool) {
        _allowances[from][msg.sender] -= amount;
        _balances[from] -= amount;
        _balances[to] += amount;
        return true;
    }
}

// Mock ERC20 Token
contract MockERC20 is IERC20 {
    mapping(address => uint256) private _balances;
    mapping(address => mapping(address => uint256)) private _allowances;
    uint256 private _totalSupply;

    function mint(address to, uint256 amount) external {
        _balances[to] += amount;
        _totalSupply += amount;
    }

    function totalSupply() external view returns (uint256) {
        return _totalSupply;
    }

    function balanceOf(address account) external view returns (uint256) {
        return _balances[account];
    }

    function transfer(address to, uint256 amount) external returns (bool) {
        _balances[msg.sender] -= amount;
        _balances[to] += amount;
        return true;
    }

    function allowance(address owner, address spender) external view returns (uint256) {
        return _allowances[owner][spender];
    }

    function approve(address spender, uint256 amount) external returns (bool) {
        _allowances[msg.sender][spender] = amount;
        return true;
    }

    function transferFrom(address from, address to, uint256 amount) external returns (bool) {
        _allowances[from][msg.sender] -= amount;
        _balances[from] -= amount;
        _balances[to] += amount;
        return true;
    }
}

// Mock Chainlink Price Feed
contract MockAggregatorV3 {
    int256 private _price;

    function setPrice(int256 price) external {
        _price = price;
    }

    function latestRoundData()
        external
        view
        returns (uint80 roundId, int256 answer, uint256 startedAt, uint256 updatedAt, uint80 answeredInRound)
    {
        return (1, _price, block.timestamp, block.timestamp, 1);
    }
}

// Mock Uniswap V2 Router
contract MockUniswapV2Router {
    MockUSDC public usdc;
    address public weth;

    constructor(address _usdc) {
        usdc = MockUSDC(_usdc);
        weth = address(this); // Use self as WETH for testing
    }

    function WETH() external view returns (address) {
        return weth;
    }

    function swapExactETHForTokens(uint256 amountOutMin, address[] calldata path, address to, uint256)
        external
        payable
        returns (uint256[] memory amounts)
    {
        require(msg.value > 0, "No ETH sent");
        require(path[0] == weth, "Invalid path");
        require(path[1] == address(usdc), "Invalid path");

        // Mock: 1 ETH = 2000 USDC
        uint256 usdcAmount = (msg.value * 2000e6) / 1e18;
        require(usdcAmount >= amountOutMin, "Slippage too high");

        // Mint USDC to recipient
        usdc.mint(to, usdcAmount);

        amounts = new uint256[](2);
        amounts[0] = msg.value;
        amounts[1] = usdcAmount;
    }

    function swapExactTokensForTokens(
        uint256 amountIn,
        uint256 amountOutMin,
        address[] calldata path,
        address to,
        uint256
    ) external returns (uint256[] memory amounts) {
        require(amountIn > 0, "No tokens sent");
        require(path[1] == address(usdc), "Invalid path");

        // Transfer input tokens from sender
        IERC20(path[0]).transferFrom(msg.sender, address(this), amountIn);

        // Mock: 1 Token = 10 USDC
        uint256 usdcAmount = (amountIn * 10e6) / 1e18;
        require(usdcAmount >= amountOutMin, "Slippage too high");

        // Mint USDC to recipient
        usdc.mint(to, usdcAmount);

        amounts = new uint256[](2);
        amounts[0] = amountIn;
        amounts[1] = usdcAmount;
    }

    function getAmountsOut(uint256 amountIn, address[] calldata path) external view returns (uint256[] memory amounts) {
        amounts = new uint256[](2);
        amounts[0] = amountIn;

        if (path[0] == weth) {
            // ETH -> USDC: 1 ETH = 2000 USDC
            amounts[1] = (amountIn * 2000e6) / 1e18;
        } else {
            // Token -> USDC: 1 Token = 10 USDC
            amounts[1] = (amountIn * 10e6) / 1e18;
        }
    }

    receive() external payable {}
}

contract KipuBankV3Test is Test {
    KipuBankV3 public bank;
    MockUSDC public usdc;
    MockERC20 public token;
    MockAggregatorV3 public priceFeed;
    MockUniswapV2Router public router;

    address public admin = address(this);
    address public user1 = address(0x1);
    address public user2 = address(0x2);
    address public operator = address(0x3);

    uint256 public constant BANK_CAP = 1_000_000e6; // 1M USDC
    uint256 public constant MAX_WITHDRAWAL = 10_000e6; // 10k USDC

    // Events to test
    event KipuBank_Deposit(
        address indexed client,
        address indexed tokenIn,
        uint256 amountIn,
        uint256 usdcReceived,
        uint256 totalBalanceUsdc
    );
    event KipuBank_Withdraw(address indexed client, uint256 amount, uint256 totalBalanceUsdc);
    event KipuBank_TokenAdded(address indexed token);
    event KipuBank_TokenRemoved(address indexed token);
    event KipuBank_Paused(address account);
    event KipuBank_Unpaused(address account);

    function setUp() public {
        // Deploy mocks
        usdc = new MockUSDC();
        token = new MockERC20();
        priceFeed = new MockAggregatorV3();
        router = new MockUniswapV2Router(address(usdc));

        // Set ETH price to $2000
        priceFeed.setPrice(2000e8);

        // Deploy KipuBankV3
        bank = new KipuBankV3(address(usdc), address(priceFeed), address(router), BANK_CAP, MAX_WITHDRAWAL, admin);

        // Fund users with ETH
        vm.deal(user1, 100 ether);
        vm.deal(user2, 100 ether);

        // Fund users with tokens
        token.mint(user1, 1000e18);
        token.mint(user2, 1000e18);

        // Fund bank with USDC for withdrawals
        usdc.mint(address(bank), 1_000_000e6);
    }

    /*//////////////////////////////////////////////////////////////
                           CONSTRUCTOR TESTS
    //////////////////////////////////////////////////////////////*/

    function testConstructor() public view {
        assertEq(address(bank.i_usdcToken()), address(usdc));
        assertEq(address(bank.i_uniswapRouter()), address(router));
        assertEq(bank.i_bankCap(), BANK_CAP);
        assertEq(bank.i_maxWithdrawalPerTx(), MAX_WITHDRAWAL);

        // Check if ETH and USDC are supported by default
        assertTrue(bank.isTokenSupported(address(0)));
        assertTrue(bank.isTokenSupported(address(usdc)));
    }

    function testConstructorRevertsWithZeroAddress() public {
        vm.expectRevert(KipuBankV3.KipuBank_ZeroAddress.selector);
        new KipuBankV3(address(0), address(priceFeed), address(router), BANK_CAP, MAX_WITHDRAWAL, admin);

        vm.expectRevert(KipuBankV3.KipuBank_ZeroAddress.selector);
        new KipuBankV3(address(usdc), address(0), address(router), BANK_CAP, MAX_WITHDRAWAL, admin);

        vm.expectRevert(KipuBankV3.KipuBank_ZeroAddress.selector);
        new KipuBankV3(address(usdc), address(priceFeed), address(0), BANK_CAP, MAX_WITHDRAWAL, admin);

        vm.expectRevert(KipuBankV3.KipuBank_ZeroAddress.selector);
        new KipuBankV3(address(usdc), address(priceFeed), address(router), BANK_CAP, MAX_WITHDRAWAL, address(0));
    }

    function testConstructorRevertsWithZeroAmount() public {
        vm.expectRevert(KipuBankV3.KipuBank_NonPositiveAmount.selector);
        new KipuBankV3(address(usdc), address(priceFeed), address(router), 0, MAX_WITHDRAWAL, admin);

        vm.expectRevert(KipuBankV3.KipuBank_NonPositiveAmount.selector);
        new KipuBankV3(address(usdc), address(priceFeed), address(router), BANK_CAP, 0, admin);
    }

    /*//////////////////////////////////////////////////////////////
                          DEPOSIT ETH TESTS
    //////////////////////////////////////////////////////////////*/

    function testDepositEth() public {
        uint256 depositAmount = 1 ether;
        uint256 expectedUsdc = 2000e6; // 1 ETH = 2000 USDC

        vm.startPrank(user1);

        vm.expectEmit(true, true, false, true);
        emit KipuBank_Deposit(user1, address(0), depositAmount, expectedUsdc, expectedUsdc);

        bank.depositEth{value: depositAmount}();

        assertEq(bank.getBalance(user1), expectedUsdc);

        (uint256 deposits, uint256 withdrawals, uint256 bankBalance,,,) = bank.getBankState();
        assertEq(deposits, 1);
        assertEq(withdrawals, 0);
        assertEq(bankBalance, expectedUsdc);

        vm.stopPrank();
    }

    function testDepositEthMultipleTimes() public {
        vm.startPrank(user1);

        bank.depositEth{value: 1 ether}();
        assertEq(bank.getBalance(user1), 2000e6);

        bank.depositEth{value: 2 ether}();
        assertEq(bank.getBalance(user1), 6000e6); // 1 ETH + 2 ETH = 3 ETH = 6000 USDC

        vm.stopPrank();
    }

    function testDepositEthRevertsWhenZero() public {
        vm.startPrank(user1);

        vm.expectRevert(KipuBankV3.KipuBank_NonPositiveAmount.selector);
        bank.depositEth{value: 0}();

        vm.stopPrank();
    }

    function testDepositEthRevertsWhenPaused() public {
        bank.pause();

        vm.startPrank(user1);

        vm.expectRevert(KipuBankV3.KipuBank_ContractPaused.selector);
        bank.depositEth{value: 1 ether}();

        vm.stopPrank();
    }

    function testDepositEthRevertsWhenBankCapExceeded() public {
        // Deposit enough to reach near bank cap
        vm.startPrank(user1);
        vm.deal(user1, 600 ether); // 600 ETH = 1.2M USDC, exceeds 1M cap

        vm.expectRevert(abi.encodeWithSelector(KipuBankV3.KipuBank_ExceedsBankCap.selector, 1_200_000e6, BANK_CAP));
        bank.depositEth{value: 600 ether}();

        vm.stopPrank();
    }

    function testReceiveFunctionDepositsEth() public {
        uint256 depositAmount = 1 ether;
        uint256 expectedUsdc = 2000e6;

        vm.startPrank(user1);

        (bool success,) = address(bank).call{value: depositAmount}("");
        assertTrue(success);

        assertEq(bank.getBalance(user1), expectedUsdc);

        vm.stopPrank();
    }

    /*//////////////////////////////////////////////////////////////
                         DEPOSIT TOKEN TESTS
    //////////////////////////////////////////////////////////////*/

    function testDepositToken() public {
        // Add token to supported list
        bank.addSupportedToken(address(token));

        uint256 depositAmount = 10e18;
        uint256 expectedUsdc = 100e6; // 10 tokens * 10 USDC/token

        vm.startPrank(user1);
        token.approve(address(bank), depositAmount);

        vm.expectEmit(true, true, false, true);
        emit KipuBank_Deposit(user1, address(token), depositAmount, expectedUsdc, expectedUsdc);

        bank.depositToken(address(token), depositAmount);

        assertEq(bank.getBalance(user1), expectedUsdc);

        vm.stopPrank();
    }

    function testDepositUsdcDirectly() public {
        uint256 depositAmount = 1000e6; // 1000 USDC

        // Mint USDC to user1
        usdc.mint(user1, depositAmount);

        vm.startPrank(user1);
        usdc.approve(address(bank), depositAmount);

        vm.expectEmit(true, true, false, true);
        emit KipuBank_Deposit(user1, address(usdc), depositAmount, depositAmount, depositAmount);

        bank.depositToken(address(usdc), depositAmount);

        assertEq(bank.getBalance(user1), depositAmount);

        vm.stopPrank();
    }

    function testDepositTokenRevertsWhenNotSupported() public {
        vm.startPrank(user1);
        token.approve(address(bank), 10e18);

        vm.expectRevert(abi.encodeWithSelector(KipuBankV3.KipuBank_TokenNotSupported.selector, address(token)));
        bank.depositToken(address(token), 10e18);

        vm.stopPrank();
    }

    function testDepositTokenRevertsWhenZero() public {
        bank.addSupportedToken(address(token));

        vm.startPrank(user1);

        vm.expectRevert(KipuBankV3.KipuBank_NonPositiveAmount.selector);
        bank.depositToken(address(token), 0);

        vm.stopPrank();
    }

    /*//////////////////////////////////////////////////////////////
                          WITHDRAWAL TESTS
    //////////////////////////////////////////////////////////////*/

    function testWithdrawUsdc() public {
        // First deposit
        vm.startPrank(user1);
        bank.depositEth{value: 1 ether}();

        uint256 balanceBefore = usdc.balanceOf(user1);
        uint256 withdrawAmount = 1000e6;

        vm.expectEmit(true, false, false, true);
        emit KipuBank_Withdraw(user1, withdrawAmount, 1000e6);

        bank.withdrawUsdc(withdrawAmount);

        assertEq(bank.getBalance(user1), 1000e6); // 2000 - 1000
        assertEq(usdc.balanceOf(user1), balanceBefore + withdrawAmount);

        (uint256 deposits, uint256 withdrawals, uint256 bankBalance,,,) = bank.getBankState();
        assertEq(deposits, 1);
        assertEq(withdrawals, 1);
        assertEq(bankBalance, 1000e6);

        vm.stopPrank();
    }

    function testWithdrawUsdcRevertsWhenInsufficientBalance() public {
        vm.startPrank(user1);
        bank.depositEth{value: 1 ether}(); // 2000 USDC

        vm.expectRevert(abi.encodeWithSelector(KipuBankV3.KipuBank_InsufficientBalance.selector, 3000e6, 2000e6));
        bank.withdrawUsdc(3000e6);

        vm.stopPrank();
    }

    function testWithdrawUsdcRevertsWhenExceedsLimit() public {
        // Deposit large amount
        vm.startPrank(user1);
        vm.deal(user1, 10 ether);
        bank.depositEth{value: 10 ether}(); // 20,000 USDC

        vm.expectRevert(
            abi.encodeWithSelector(KipuBankV3.KipuBank_ExceedsWithdrawalLimit.selector, 15_000e6, MAX_WITHDRAWAL)
        );
        bank.withdrawUsdc(15_000e6);

        vm.stopPrank();
    }

    function testWithdrawUsdcRevertsWhenZero() public {
        vm.startPrank(user1);

        vm.expectRevert(KipuBankV3.KipuBank_NonPositiveAmount.selector);
        bank.withdrawUsdc(0);

        vm.stopPrank();
    }

    function testWithdrawUsdcRevertsWhenPaused() public {
        vm.startPrank(user1);
        bank.depositEth{value: 1 ether}();
        vm.stopPrank();

        bank.pause();

        vm.startPrank(user1);

        vm.expectRevert(KipuBankV3.KipuBank_ContractPaused.selector);
        bank.withdrawUsdc(1000e6);

        vm.stopPrank();
    }

    /*//////////////////////////////////////////////////////////////
                          ADMIN TESTS
    //////////////////////////////////////////////////////////////*/

    function testAddSupportedToken() public {
        address newToken = address(0x123);

        vm.expectEmit(true, false, false, false);
        emit KipuBank_TokenAdded(newToken);

        bank.addSupportedToken(newToken);

        assertTrue(bank.isTokenSupported(newToken));
    }

    function testAddSupportedTokenRevertsWhenNotAdmin() public {
        vm.startPrank(user1);

        vm.expectRevert();
        bank.addSupportedToken(address(0x123));

        vm.stopPrank();
    }

    function testRemoveSupportedToken() public {
        address newToken = address(0x123);
        bank.addSupportedToken(newToken);

        vm.expectEmit(true, false, false, false);
        emit KipuBank_TokenRemoved(newToken);

        bank.removeSupportedToken(newToken);

        assertFalse(bank.isTokenSupported(newToken));
    }

    function testRemoveSupportedTokenRevertsForUsdc() public {
        vm.expectRevert(KipuBankV3.KipuBank_NonPositiveAmount.selector);
        bank.removeSupportedToken(address(usdc));
    }

    function testPause() public {
        vm.expectEmit(false, false, false, true);
        emit KipuBank_Paused(admin);

        bank.pause();

        (,,,,, bool paused) = bank.getBankState();
        assertTrue(paused);
    }

    function testUnpause() public {
        bank.pause();

        vm.expectEmit(false, false, false, true);
        emit KipuBank_Unpaused(admin);

        bank.unpause();

        (,,,,, bool paused) = bank.getBankState();
        assertFalse(paused);
    }

    function testPauseRevertsWhenNotAdmin() public {
        vm.startPrank(user1);

        vm.expectRevert();
        bank.pause();

        vm.stopPrank();
    }

    function testEmergencyWithdraw() public {
        uint256 amount = 1000e6;
        uint256 balanceBefore = usdc.balanceOf(admin);

        bank.emergencyWithdraw(address(usdc), amount, admin);

        assertEq(usdc.balanceOf(admin), balanceBefore + amount);
    }

    function testEmergencyWithdrawEth() public {
        // Send ETH to bank
        vm.deal(address(bank), 10 ether);

        uint256 balanceBefore = user1.balance;
        uint256 amount = 5 ether;

        bank.emergencyWithdraw(address(0), amount, user1);

        assertEq(user1.balance, balanceBefore + amount);
    }

    function testEmergencyWithdrawRevertsWhenNotAdmin() public {
        vm.startPrank(user1);

        vm.expectRevert();
        bank.emergencyWithdraw(address(usdc), 1000e6, user1);

        vm.stopPrank();
    }

    /*//////////////////////////////////////////////////////////////
                          VIEW FUNCTION TESTS
    //////////////////////////////////////////////////////////////*/

    function testGetBalance() public {
        vm.startPrank(user1);
        bank.depositEth{value: 1 ether}();
        vm.stopPrank();

        assertEq(bank.getBalance(user1), 2000e6);
        assertEq(bank.getBalance(user2), 0);
    }

    function testGetBankState() public {
        vm.startPrank(user1);
        bank.depositEth{value: 1 ether}();
        bank.withdrawUsdc(500e6);
        vm.stopPrank();

        (uint256 deposits, uint256 withdrawals, uint256 bankBalance, uint256 cap, uint256 maxWithdrawal, bool paused) =
            bank.getBankState();

        assertEq(deposits, 1);
        assertEq(withdrawals, 1);
        assertEq(bankBalance, 1500e6);
        assertEq(cap, BANK_CAP);
        assertEq(maxWithdrawal, MAX_WITHDRAWAL);
        assertFalse(paused);
    }

    function testIsTokenSupported() public {
        assertTrue(bank.isTokenSupported(address(0))); // ETH
        assertTrue(bank.isTokenSupported(address(usdc))); // USDC
        assertFalse(bank.isTokenSupported(address(token))); // Not added yet

        bank.addSupportedToken(address(token));
        assertTrue(bank.isTokenSupported(address(token)));
    }

    function testGetExpectedUsdcOut() public {
        // Test ETH -> USDC
        uint256 expectedUsdc = bank.getExpectedUsdcOut(address(0), 1 ether);
        assertEq(expectedUsdc, 2000e6);

        // Test USDC -> USDC
        expectedUsdc = bank.getExpectedUsdcOut(address(usdc), 1000e6);
        assertEq(expectedUsdc, 1000e6);

        // Test Token -> USDC
        bank.addSupportedToken(address(token));
        expectedUsdc = bank.getExpectedUsdcOut(address(token), 10e18);
        assertEq(expectedUsdc, 100e6);

        // Test zero amount
        expectedUsdc = bank.getExpectedUsdcOut(address(0), 0);
        assertEq(expectedUsdc, 0);
    }

    /*//////////////////////////////////////////////////////////////
                          ACCESS CONTROL TESTS
    //////////////////////////////////////////////////////////////*/

    function testHasAdminRole() public view {
        assertTrue(bank.hasRole(bank.ADMIN_ROLE(), admin));
        assertFalse(bank.hasRole(bank.ADMIN_ROLE(), user1));
    }

    function testGrantOperatorRole() public {
        bytes32 operatorRole = bank.OPERATOR_ROLE();

        bank.grantRole(operatorRole, operator);
        assertTrue(bank.hasRole(operatorRole, operator));
    }

    /*//////////////////////////////////////////////////////////////
                          INTEGRATION TESTS
    //////////////////////////////////////////////////////////////*/

    function testMultipleUsersDepositAndWithdraw() public {
        // User1 deposits ETH
        vm.startPrank(user1);
        bank.depositEth{value: 2 ether}();
        assertEq(bank.getBalance(user1), 4000e6);
        vm.stopPrank();

        // User2 deposits ETH
        vm.startPrank(user2);
        bank.depositEth{value: 1 ether}();
        assertEq(bank.getBalance(user2), 2000e6);
        vm.stopPrank();

        // Check bank state
        (uint256 deposits,, uint256 bankBalance,,,) = bank.getBankState();
        assertEq(deposits, 2);
        assertEq(bankBalance, 6000e6);

        // User1 withdraws
        vm.startPrank(user1);
        bank.withdrawUsdc(1000e6);
        assertEq(bank.getBalance(user1), 3000e6);
        vm.stopPrank();

        // User2 withdraws
        vm.startPrank(user2);
        bank.withdrawUsdc(500e6);
        assertEq(bank.getBalance(user2), 1500e6);
        vm.stopPrank();

        // Final bank state
        (, uint256 withdrawals, uint256 finalBalance,,,) = bank.getBankState();
        assertEq(withdrawals, 2);
        assertEq(finalBalance, 4500e6);
    }

    function testFuzzDepositEth(uint256 amount) public {
        vm.assume(amount > 0 && amount <= 100 ether);

        uint256 expectedUsdc = (amount * 2000e6) / 1e18;
        vm.assume(expectedUsdc <= BANK_CAP);

        vm.deal(user1, amount);
        vm.startPrank(user1);

        bank.depositEth{value: amount}();

        assertEq(bank.getBalance(user1), expectedUsdc);

        vm.stopPrank();
    }

    function testFuzzWithdrawUsdc(uint256 depositAmount, uint256 withdrawAmount) public {
        vm.assume(depositAmount > 0 && depositAmount <= 10 ether);
        vm.assume(withdrawAmount > 0 && withdrawAmount <= MAX_WITHDRAWAL);

        uint256 expectedUsdc = (depositAmount * 2000e6) / 1e18;
        vm.assume(withdrawAmount <= expectedUsdc);

        vm.deal(user1, depositAmount);
        vm.startPrank(user1);

        bank.depositEth{value: depositAmount}();
        bank.withdrawUsdc(withdrawAmount);

        assertEq(bank.getBalance(user1), expectedUsdc - withdrawAmount);

        vm.stopPrank();
    }

    /*//////////////////////////////////////////////////////////////
                          FALLBACK TESTS
    //////////////////////////////////////////////////////////////*/

    function testFallbackReverts() public {
        vm.startPrank(user1);

        (bool success, bytes memory data) = address(bank).call(abi.encodeWithSignature("nonExistentFunction()"));

        assertFalse(success);
        assertEq(string(data), string(abi.encodeWithSignature("Error(string)", "KipuBankV3: Function not found")));

        vm.stopPrank();
    }
}
