// SPDX-License-Identifier: MIT
pragma solidity 0.8.30;

import {Script, console} from "forge-std/Script.sol";
import {KipuBankV3} from "../src/KipuBankV3.sol";

contract DeployKipuBankV3 is Script {
    // Sepolia addresses
    address constant SEPOLIA_USDC = 0x1c7D4B196Cb0C7B01d743Fbc6116a902379C7238; // Sepolia USDC
    address constant SEPOLIA_ETH_USD_PRICE_FEED = 0x694AA1769357215DE4FAC081bf1f309aDC325306; // Chainlink ETH/USD
    address constant SEPOLIA_UNISWAP_V2_ROUTER = 0xC532a74256D3Db42D0Bf7a0400fEFDbad7694008; // Uniswap V2 Router

    // Bank parameters
    uint256 constant BANK_CAP = 1_000_000e6; // 1M USDC (6 decimals)
    uint256 constant MAX_WITHDRAWAL_PER_TX = 10_000e6; // 10k USDC (6 decimals)

    function run() external returns (KipuBankV3) {
        // Get deployer address from private key (accepts with or without 0x prefix)
        uint256 deployerPrivateKey = vm.envUint("PRIVATE_KEY");
        address deployer = vm.addr(deployerPrivateKey);

        console.log("Deploying KipuBankV3 to Sepolia...");
        console.log("Deployer address:", deployer);
        console.log("Deployer balance:", deployer.balance);

        vm.startBroadcast(deployerPrivateKey);

        KipuBankV3 kipuBank = new KipuBankV3(
            SEPOLIA_USDC,
            SEPOLIA_ETH_USD_PRICE_FEED,
            SEPOLIA_UNISWAP_V2_ROUTER,
            BANK_CAP,
            MAX_WITHDRAWAL_PER_TX,
            deployer // Admin address
        );

        vm.stopBroadcast();

        console.log("KipuBankV3 deployed at:", address(kipuBank));
        console.log("Bank Cap:", BANK_CAP);
        console.log("Max Withdrawal Per Tx:", MAX_WITHDRAWAL_PER_TX);
        console.log("Admin:", deployer);

        return kipuBank;
    }
}

