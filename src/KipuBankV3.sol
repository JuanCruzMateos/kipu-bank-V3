// SPDX-License-Identifier: MIT
pragma solidity 0.8.30;

import {AccessControl} from "@openzeppelin/contracts/access/AccessControl.sol";
import {ReentrancyGuard} from "@openzeppelin/contracts/utils/ReentrancyGuard.sol";
import {IERC20} from "@openzeppelin/contracts/token/ERC20/IERC20.sol";
import {SafeERC20} from "@openzeppelin/contracts/token/ERC20/utils/SafeERC20.sol";
import {AggregatorV3Interface} from "@chainlink/contracts/src/v0.8/interfaces/AggregatorV3Interface.sol";

/// @notice Uniswap V2 Router Interface
interface IUniswapV2Router02 {
    function swapExactTokensForTokens(
        uint256 amountIn,
        uint256 amountOutMin,
        address[] calldata path,
        address to,
        uint256 deadline
    ) external returns (uint256[] memory amounts);

    function swapExactETHForTokens(uint256 amountOutMin, address[] calldata path, address to, uint256 deadline)
        external
        payable
        returns (uint256[] memory amounts);

    function getAmountsOut(uint256 amountIn, address[] calldata path) external view returns (uint256[] memory amounts);

    function WETH() external pure returns (address);
}

/// @title KipuBank V3 - Advanced Multi-Token Banking with Uniswap V2 Integration
/// @notice This contract is for educational purposes. DO NOT USE IN PRODUCTION.
/// @author juancruzmateos
contract KipuBankV3 is AccessControl, ReentrancyGuard {
    using SafeERC20 for IERC20;

    // ============ CONSTANTS ============

    /// @notice Role identifier for bank administrators
    bytes32 public constant ADMIN_ROLE = keccak256("ADMIN_ROLE");

    /// @notice Role identifier for bank operators
    bytes32 public constant OPERATOR_ROLE = keccak256("OPERATOR_ROLE");

    /// @notice Address representing native ETH in token accounting
    address public constant NATIVE_TOKEN = address(0);

    /// @notice USDC token address for internal accounting (6 decimals)
    address public immutable i_usdcToken;

    /// @notice Chainlink ETH/USD price feed address
    AggregatorV3Interface public immutable i_ethUsdPriceFeed;

    /// @notice Uniswap V2 Router address
    IUniswapV2Router02 public immutable i_uniswapRouter;

    /// @notice WETH address from Uniswap
    address public immutable i_weth;

    /// @notice Maximum bank cap in USDC (6 decimals)
    uint256 public immutable i_bankCap;

    /// @notice Maximum withdrawal per transaction in USDC (6 decimals)
    uint256 public immutable i_maxWithdrawalPerTx;

    /// @notice Slippage tolerance in basis points (e.g., 50 = 0.5%)
    uint256 public constant SLIPPAGE_TOLERANCE_BPS = 50;

    // ============ STATE VARIABLES ============

    /// @notice Total number of deposit operations performed
    uint128 private s_totalNumberOfDeposits;

    /// @notice Total number of withdrawal operations performed
    uint128 private s_totalNumberOfWithdrawals;

    /// @notice Current total bank balance in USDC (6 decimals)
    uint256 private s_currentBankBalanceUsdc;

    /// @notice Mapping of client address => USDC balance (6 decimals)
    mapping(address => uint256) private s_balances;

    /// @notice Mapping of token address => whether token is supported
    mapping(address => bool) private s_supportedTokens;

    /// @notice Emergency pause state
    bool private s_paused;

    // ============ EVENTS ============

    /// @notice Emitted when a deposit is successful
    /// @param client Address of the client making the deposit
    /// @param tokenIn Address of the token being deposited (address(0) for ETH)
    /// @param amountIn Amount deposited in token's native decimals
    /// @param usdcReceived USDC amount credited after swap (6 decimals)
    /// @param totalBalanceUsdc Total client balance in USDC after deposit
    event KipuBank_Deposit(
        address indexed client,
        address indexed tokenIn,
        uint256 amountIn,
        uint256 usdcReceived,
        uint256 totalBalanceUsdc
    );

    /// @notice Emitted when a withdrawal is successful
    /// @param client Address of the client making the withdrawal
    /// @param amount Amount withdrawn in USDC (6 decimals)
    /// @param totalBalanceUsdc Total client balance in USDC after withdrawal
    event KipuBank_Withdraw(address indexed client, uint256 amount, uint256 totalBalanceUsdc);

    /// @notice Emitted when a token swap occurs
    /// @param tokenIn Address of input token
    /// @param amountIn Amount of input token
    /// @param usdcOut Amount of USDC received
    event KipuBank_Swap(address indexed tokenIn, uint256 amountIn, uint256 usdcOut);

    /// @notice Emitted when a new token is added to supported tokens
    /// @param token Address of the token
    event KipuBank_TokenAdded(address indexed token);

    /// @notice Emitted when a token is removed from supported tokens
    /// @param token Address of the token
    event KipuBank_TokenRemoved(address indexed token);

    /// @notice Emitted when the contract is paused
    event KipuBank_Paused(address account);

    /// @notice Emitted when the contract is unpaused
    event KipuBank_Unpaused(address account);

    /// @notice Emitted when emergency withdrawal is performed
    /// @param token Address of the token
    /// @param amount Amount withdrawn
    /// @param to Address where tokens were sent
    event KipuBank_EmergencyWithdraw(address indexed token, uint256 amount, address to);

    // ============ ERRORS ============

    /// @notice Thrown when a deposit would exceed the global bank cap
    error KipuBank_ExceedsBankCap(uint256 requestedUsdc, uint256 availableUsdc);

    /// @notice Thrown when a client requests more than their vault balance
    error KipuBank_InsufficientBalance(uint256 requested, uint256 available);

    /// @notice Thrown when a provided amount is zero (non-positive)
    error KipuBank_NonPositiveAmount();

    /// @notice Thrown when a withdrawal request exceeds per-tx limit
    error KipuBank_ExceedsWithdrawalLimit(uint256 requestedUsdc, uint256 maxAllowedUsdc);

    /// @notice Thrown when native transfer fails
    error KipuBank_TransferFailed();

    /// @notice Thrown when token is not supported
    error KipuBank_TokenNotSupported(address token);

    /// @notice Thrown when contract is paused
    error KipuBank_ContractPaused();

    /// @notice Thrown when swap fails or returns insufficient output
    error KipuBank_SwapFailed();

    /// @notice Thrown when zero address is provided
    error KipuBank_ZeroAddress();

    // ============ MODIFIERS ============

    /// @notice Reverts if amount is zero
    modifier onlyPositiveAmount(uint256 amount) {
        if (amount == 0) revert KipuBank_NonPositiveAmount();
        _;
    }

    /// @notice Reverts if contract is paused
    modifier whenNotPaused() {
        if (s_paused) revert KipuBank_ContractPaused();
        _;
    }

    /// @notice Reverts if token is not supported
    modifier onlySupportedToken(address token) {
        if (!s_supportedTokens[token]) revert KipuBank_TokenNotSupported(token);
        _;
    }

    // ============ CONSTRUCTOR ============

    /// @notice Constructor sets immutable bank parameters and initializes access control
    /// @param _usdcToken Address of USDC token for internal accounting
    /// @param _ethUsdPriceFeed Address of Chainlink ETH/USD price feed
    /// @param _uniswapRouter Address of Uniswap V2 Router
    /// @param _bankCap Maximum total USDC value the bank may hold (6 decimals)
    /// @param _maxWithdrawalPerTx Maximum USDC value withdrawable in one tx (6 decimals)
    /// @param _admin Address to be granted admin role
    constructor(
        address _usdcToken,
        address _ethUsdPriceFeed,
        address _uniswapRouter,
        uint256 _bankCap,
        uint256 _maxWithdrawalPerTx,
        address _admin
    ) {
        if (_usdcToken == address(0)) revert KipuBank_ZeroAddress();
        if (_ethUsdPriceFeed == address(0)) revert KipuBank_ZeroAddress();
        if (_uniswapRouter == address(0)) revert KipuBank_ZeroAddress();
        if (_bankCap == 0) revert KipuBank_NonPositiveAmount();
        if (_maxWithdrawalPerTx == 0) revert KipuBank_NonPositiveAmount();
        if (_admin == address(0)) revert KipuBank_ZeroAddress();

        i_usdcToken = _usdcToken;
        i_ethUsdPriceFeed = AggregatorV3Interface(_ethUsdPriceFeed);
        i_uniswapRouter = IUniswapV2Router02(_uniswapRouter);
        i_weth = i_uniswapRouter.WETH();
        i_bankCap = _bankCap;
        i_maxWithdrawalPerTx = _maxWithdrawalPerTx;

        // Set up access control
        _grantRole(DEFAULT_ADMIN_ROLE, _admin);
        _grantRole(ADMIN_ROLE, _admin);
        _grantRole(OPERATOR_ROLE, _admin);

        // Initialize supported tokens
        s_supportedTokens[NATIVE_TOKEN] = true; // ETH
        s_supportedTokens[_usdcToken] = true; // USDC
    }

    // ============ EXTERNAL FUNCTIONS ============

    /// @notice Deposit native ETH into caller's vault (auto-swapped to USDC)
    /// @dev Emits {KipuBank_Deposit} event
    function depositEth() external payable nonReentrant whenNotPaused onlyPositiveAmount(msg.value) {
        // Swap ETH to USDC via Uniswap
        uint256 usdcReceived = _swapEthToUsdc(msg.value);

        // Update balances
        _creditUsdc(msg.sender, usdcReceived);

        emit KipuBank_Deposit(msg.sender, NATIVE_TOKEN, msg.value, usdcReceived, s_balances[msg.sender]);
    }

    /// @notice Deposit ERC-20 tokens into caller's vault (auto-swapped to USDC if not USDC)
    /// @param token Address of the ERC-20 token to deposit
    /// @param amount Amount of tokens to deposit
    /// @dev Emits {KipuBank_Deposit} event
    function depositToken(address token, uint256 amount)
        external
        nonReentrant
        whenNotPaused
        onlyPositiveAmount(amount)
        onlySupportedToken(token)
    {
        // Transfer tokens from user to this contract
        IERC20(token).safeTransferFrom(msg.sender, address(this), amount);

        uint256 usdcReceived;

        if (token == i_usdcToken) {
            // Direct USDC deposit - no swap needed
            usdcReceived = amount;
        } else {
            // Swap token to USDC via Uniswap
            usdcReceived = _swapTokenToUsdc(token, amount);
        }

        // Update balances
        _creditUsdc(msg.sender, usdcReceived);

        emit KipuBank_Deposit(msg.sender, token, amount, usdcReceived, s_balances[msg.sender]);
    }

    /// @notice Withdraw USDC from caller's vault
    /// @param amount Amount of USDC to withdraw (6 decimals)
    /// @dev Emits {KipuBank_Withdraw} event
    function withdrawUsdc(uint256 amount) external nonReentrant whenNotPaused onlyPositiveAmount(amount) {
        // Check balance
        uint256 balance = s_balances[msg.sender];
        if (amount > balance) revert KipuBank_InsufficientBalance(amount, balance);

        // Check withdrawal limit
        if (amount > i_maxWithdrawalPerTx) {
            revert KipuBank_ExceedsWithdrawalLimit(amount, i_maxWithdrawalPerTx);
        }

        // Update state
        unchecked {
            s_balances[msg.sender] = balance - amount;
            ++s_totalNumberOfWithdrawals;
            s_currentBankBalanceUsdc -= amount;
        }

        // Transfer USDC to user
        IERC20(i_usdcToken).safeTransfer(msg.sender, amount);

        emit KipuBank_Withdraw(msg.sender, amount, s_balances[msg.sender]);
    }

    // ============ ADMIN FUNCTIONS ============

    /// @notice Add a new supported token
    /// @param token Address of the token to add
    /// @dev Only callable by admin role
    function addSupportedToken(address token) external onlyRole(ADMIN_ROLE) {
        if (token == address(0)) revert KipuBank_ZeroAddress();
        if (s_supportedTokens[token]) revert KipuBank_NonPositiveAmount();

        s_supportedTokens[token] = true;

        emit KipuBank_TokenAdded(token);
    }

    /// @notice Remove a supported token
    /// @param token Address of the token to remove
    /// @dev Only callable by admin role
    function removeSupportedToken(address token) external onlyRole(ADMIN_ROLE) {
        if (!s_supportedTokens[token]) revert KipuBank_NonPositiveAmount();
        if (token == i_usdcToken) revert KipuBank_NonPositiveAmount(); // Cannot remove USDC

        s_supportedTokens[token] = false;

        emit KipuBank_TokenRemoved(token);
    }

    /// @notice Pause the contract
    /// @dev Only callable by admin role
    function pause() external onlyRole(ADMIN_ROLE) {
        s_paused = true;
        emit KipuBank_Paused(msg.sender);
    }

    /// @notice Unpause the contract
    /// @dev Only callable by admin role
    function unpause() external onlyRole(ADMIN_ROLE) {
        s_paused = false;
        emit KipuBank_Unpaused(msg.sender);
    }

    /// @notice Emergency withdrawal of tokens
    /// @param token Address of the token to withdraw (address(0) for ETH)
    /// @param amount Amount to withdraw
    /// @param to Address to send tokens to
    /// @dev Only callable by admin role
    function emergencyWithdraw(address token, uint256 amount, address to) external onlyRole(ADMIN_ROLE) {
        if (token == NATIVE_TOKEN) {
            _safeTransferEth(to, amount);
        } else {
            IERC20(token).safeTransfer(to, amount);
        }

        emit KipuBank_EmergencyWithdraw(token, amount, to);
    }

    /// @notice Update slippage tolerance (future enhancement placeholder)
    /// @dev This function is reserved for future implementation

    // ============ VIEW FUNCTIONS ============

    /// @notice Get a client's USDC balance
    /// @param client Address to query
    /// @return balance Balance in USDC (6 decimals)
    function getBalance(address client) external view returns (uint256) {
        return s_balances[client];
    }

    /// @notice Returns global bank state
    /// @return totalNumberOfDeposits Total number of deposit operations
    /// @return totalNumberOfWithdrawals Total number of withdrawal operations
    /// @return currentBankBalanceUsdc Current total bank balance in USDC
    /// @return bankCap Maximum bank cap in USDC
    /// @return maxWithdrawalPerTx Maximum withdrawal per transaction in USDC
    /// @return paused Whether the contract is paused
    function getBankState()
        external
        view
        returns (
            uint256 totalNumberOfDeposits,
            uint256 totalNumberOfWithdrawals,
            uint256 currentBankBalanceUsdc,
            uint256 bankCap,
            uint256 maxWithdrawalPerTx,
            bool paused
        )
    {
        return (
            s_totalNumberOfDeposits,
            s_totalNumberOfWithdrawals,
            s_currentBankBalanceUsdc,
            i_bankCap,
            i_maxWithdrawalPerTx,
            s_paused
        );
    }

    /// @notice Check if a token is supported
    /// @param token Address of the token to check
    /// @return supported Whether the token is supported
    function isTokenSupported(address token) external view returns (bool) {
        return s_supportedTokens[token];
    }

    /// @notice Get expected USDC output for a token deposit
    /// @param token Address of the token (address(0) for ETH)
    /// @param amount Amount of tokens
    /// @return usdcOut Expected USDC output (6 decimals)
    function getExpectedUsdcOut(address token, uint256 amount) external view returns (uint256) {
        if (amount == 0) return 0;

        if (token == i_usdcToken) {
            return amount;
        }

        address[] memory path;

        if (token == NATIVE_TOKEN) {
            path = new address[](2);
            path[0] = i_weth;
            path[1] = i_usdcToken;
        } else {
            path = new address[](2);
            path[0] = token;
            path[1] = i_usdcToken;
        }

        try i_uniswapRouter.getAmountsOut(amount, path) returns (uint256[] memory amounts) {
            return amounts[1];
        } catch {
            return 0;
        }
    }

    // ============ INTERNAL FUNCTIONS ============

    /// @notice Swap ETH to USDC via Uniswap V2
    /// @param ethAmount Amount of ETH to swap
    /// @return usdcReceived Amount of USDC received
    function _swapEthToUsdc(uint256 ethAmount) internal returns (uint256) {
        // Define swap path: WETH -> USDC
        address[] memory path = new address[](2);
        path[0] = i_weth;
        path[1] = i_usdcToken;

        // Get expected output
        uint256[] memory amountsOut = i_uniswapRouter.getAmountsOut(ethAmount, path);
        uint256 expectedUsdc = amountsOut[1];

        // Calculate minimum output with slippage tolerance
        uint256 minUsdcOut = (expectedUsdc * (10000 - SLIPPAGE_TOLERANCE_BPS)) / 10000;

        // Execute swap
        uint256[] memory amounts = i_uniswapRouter.swapExactETHForTokens{value: ethAmount}(
            minUsdcOut,
            path,
            address(this),
            block.timestamp + 300 // 5 minute deadline
        );

        uint256 usdcReceived = amounts[1];

        emit KipuBank_Swap(NATIVE_TOKEN, ethAmount, usdcReceived);

        return usdcReceived;
    }

    /// @notice Swap ERC-20 token to USDC via Uniswap V2
    /// @param token Address of the token to swap
    /// @param amount Amount of tokens to swap
    /// @return usdcReceived Amount of USDC received
    function _swapTokenToUsdc(address token, uint256 amount) internal returns (uint256) {
        // Approve Uniswap router to spend tokens
        IERC20(token).forceApprove(address(i_uniswapRouter), amount);

        // Define swap path: Token -> USDC
        address[] memory path = new address[](2);
        path[0] = token;
        path[1] = i_usdcToken;

        // Get expected output
        uint256[] memory amountsOut = i_uniswapRouter.getAmountsOut(amount, path);
        uint256 expectedUsdc = amountsOut[1];

        // Calculate minimum output with slippage tolerance
        uint256 minUsdcOut = (expectedUsdc * (10000 - SLIPPAGE_TOLERANCE_BPS)) / 10000;

        // Execute swap
        uint256[] memory amounts = i_uniswapRouter.swapExactTokensForTokens(
            amount,
            minUsdcOut,
            path,
            address(this),
            block.timestamp + 300 // 5 minute deadline
        );

        uint256 usdcReceived = amounts[1];

        emit KipuBank_Swap(token, amount, usdcReceived);

        return usdcReceived;
    }

    /// @notice Credit USDC to a user's balance while respecting bank cap
    /// @param user Address of the user
    /// @param usdcAmount Amount of USDC to credit
    function _creditUsdc(address user, uint256 usdcAmount) internal {
        // Check bank cap
        uint256 newBankBalanceUsdc = s_currentBankBalanceUsdc + usdcAmount;
        if (newBankBalanceUsdc > i_bankCap) {
            unchecked {
                uint256 availableUsdc = i_bankCap - s_currentBankBalanceUsdc;
                revert KipuBank_ExceedsBankCap(usdcAmount, availableUsdc);
            }
        }

        // Update state
        s_balances[user] += usdcAmount;
        unchecked {
            ++s_totalNumberOfDeposits;
        }
        s_currentBankBalanceUsdc = newBankBalanceUsdc;
    }

    /// @notice Performs a safe low-level ETH transfer
    /// @param to Recipient address
    /// @param amount Amount of wei to send
    function _safeTransferEth(address to, uint256 amount) internal {
        (bool success,) = payable(to).call{value: amount}("");
        if (!success) revert KipuBank_TransferFailed();
    }

    // ============ RECEIVE AND FALLBACK ============

    /// @notice Handles direct ETH deposits
    /// @dev Automatically swaps ETH to USDC and credits the sender's vault
    receive() external payable {
        if (msg.value > 0 && !s_paused) {
            uint256 usdcReceived = _swapEthToUsdc(msg.value);
            _creditUsdc(msg.sender, usdcReceived);

            emit KipuBank_Deposit(msg.sender, NATIVE_TOKEN, msg.value, usdcReceived, s_balances[msg.sender]);
        }
    }

    /// @notice Fallback function for calls to non-existent functions
    fallback() external payable {
        revert("KipuBankV3: Function not found");
    }
}
