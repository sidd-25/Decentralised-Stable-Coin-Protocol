// SPDX-License-Identifier: MIT
pragma solidity ^0.8.19;

import { MockV3Aggregator } from "../test/mocks/MockV3Aggregator.sol";
import { Script } from "forge-std/Script.sol";
import { ERC20Mock } from "../test/mocks/ERC20Mock.sol";

/**
 * @title HelperConfig
 * @author Sid
 * @notice Configuration contract for network-specific deployment parameters
 * @dev This contract provides different configurations for different networks (local, testnet, mainnet)
 * 
 * Purpose:
 * - Abstracts network-specific addresses and parameters
 * - Enables seamless deployment across different environments
 * - Provides mock contracts for local testing
 * - Centralizes network configuration management
 * 
 * Supported Networks:
 * - Anvil (Local): Uses mock contracts for testing
 * - Sepolia Testnet: Uses real Chainlink price feeds and testnet tokens
 * - Easily extensible for additional networks
 * 
 * @dev This contract follows the Foundry pattern for deployment configuration
 */
contract HelperConfig is Script {
    ///////////////////
    // State Variables
    ///////////////////
    
    /// @notice The currently active network configuration
    /// @dev Set in constructor based on block.chainid
    NetworkConfig public activeNetworkConfig;

    ///////////////////
    // Constants
    ///////////////////
    
    /// @notice Decimal precision for Chainlink price feeds (8 decimals)
    /// @dev Standard precision for most Chainlink USD price pairs
    uint8 public constant DECIMALS = 8;
    
    /// @notice Mock ETH/USD price for local testing ($2000 with 8 decimals)
    /// @dev Used when deploying mock price feeds on Anvil
    int256 public constant ETH_USD_PRICE = 2000e8;
    
    /// @notice Mock BTC/USD price for local testing ($1000 with 8 decimals)
    /// @dev Used when deploying mock price feeds on Anvil
    int256 public constant BTC_USD_PRICE = 1000e8;

    ///////////////////
    // Types
    ///////////////////
    
    /**
     * @notice Configuration structure for network-specific parameters
     * @dev Contains all addresses and keys needed for protocol deployment
     * @param wethUsdPriceFeed Address of the WETH/USD Chainlink price feed
     * @param wbtcUsdPriceFeed Address of the WBTC/USD Chainlink price feed  
     * @param weth Address of the WETH token contract
     * @param wbtc Address of the WBTC token contract
     * @param deployerKey Private key for deployment transactions
     */
    struct NetworkConfig {
        address wethUsdPriceFeed;
        address wbtcUsdPriceFeed;
        address weth;
        address wbtc;
        uint256 deployerKey;
    }

    /// @notice Default private key for Anvil local development
    /// @dev This is the first account in Anvil's default mnemonic - NEVER use in production
    uint256 public DEFAULT_ANVIL_PRIVATE_KEY = 0xac0974bec39a17e36ba4a6b4d238ff944bacb478cbed5efcae784d7bf4f2ff80;

    ///////////////////
    // Constructor
    ///////////////////
    
    /**
     * @notice Initializes the HelperConfig with the appropriate network configuration
     * @dev Automatically detects the network based on block.chainid and sets activeNetworkConfig
     * 
     * Network Detection:
     * - Chain ID 11155111: Sepolia testnet (uses real Chainlink feeds)
     * - All others: Anvil local network (uses mock contracts)
     * 
     * @dev This pattern allows the same deployment script to work across different networks
     */
    constructor() {
        if (block.chainid == 11_155_111) {
            activeNetworkConfig = getSepoliaEthConfig();
        } else {
            activeNetworkConfig = getOrCreateAnvilEthConfig();
        }
    }

    ///////////////////
    // Network Configuration Functions
    ///////////////////
    
    /**
     * @notice Returns the network configuration for Sepolia testnet
     * @dev Uses real Chainlink price feeds and testnet token addresses
     * @return sepoliaNetworkConfig Configuration struct with Sepolia-specific addresses
     * 
     * Sepolia Addresses:
     * - ETH/USD Price Feed: Official Chainlink feed for Sepolia
     * - BTC/USD Price Feed: Official Chainlink feed for Sepolia  
     * - WETH: Sepolia testnet WETH contract
     * - WBTC: Sepolia testnet WBTC contract
     * - Deployer Key: Retrieved from environment variable PRIVATE_KEY
     * 
     * @dev Private key is loaded from environment for security
     * @dev Make sure to set PRIVATE_KEY in your .env file for Sepolia deployments
     */
    function getSepoliaEthConfig() public view returns (NetworkConfig memory sepoliaNetworkConfig) {
        sepoliaNetworkConfig = NetworkConfig({
            wethUsdPriceFeed: 0x694AA1769357215DE4FAC081bf1f309aDC325306, // ETH/USD Chainlink feed
            wbtcUsdPriceFeed: 0x1b44F3514812d835EB1BDB0acB33d3fA3351Ee43, // BTC/USD Chainlink feed
            weth: 0xdd13E55209Fd76AfE204dBda4007C227904f0a81,             // Sepolia WETH
            wbtc: 0x8f3Cf7ad23Cd3CaDbD9735AFf958023239c6A063,             // Sepolia WBTC
            deployerKey: vm.envUint("PRIVATE_KEY")                        // From environment
        });
    }

    /**
     * @notice Returns or creates the network configuration for Anvil local network
     * @dev Deploys mock contracts if they haven't been deployed yet for local testing
     * @return anvilNetworkConfig Configuration struct with mock contract addresses
     * 
     * Mock Deployment Process:
     * 1. Checks if mock contracts are already deployed (optimization)
     * 2. Deploys MockV3Aggregator contracts for ETH/USD and BTC/USD price feeds
     * 3. Deploys ERC20Mock contracts for WETH and WBTC tokens
     * 4. Returns configuration with all mock addresses
     * 
     * Mock Parameters:
     * - ETH/USD Price: $2000 (with 8 decimals)
     * - BTC/USD Price: $1000 (with 8 decimals)  
     * - Token Supply: 1000 tokens each (with 8 decimals)
     * - Deployer Key: Default Anvil private key
     * 
     * @dev This function is idempotent - calling it multiple times won't redeploy mocks
     * @dev Mock contracts provide realistic testing environment for local development
     */
    function getOrCreateAnvilEthConfig() public returns (NetworkConfig memory anvilNetworkConfig) {
        // Optimization: Return existing config if mocks are already deployed
        if (activeNetworkConfig.wethUsdPriceFeed != address(0)) {
            return activeNetworkConfig;
        }

        // Deploy mock contracts for local testing
        vm.startBroadcast();
        
        // Deploy mock Chainlink price feeds with initial prices
        MockV3Aggregator ethUsdPriceFeed = new MockV3Aggregator(DECIMALS, ETH_USD_PRICE);
        MockV3Aggregator btcUsdPriceFeed = new MockV3Aggregator(DECIMALS, BTC_USD_PRICE);
        
        // Deploy mock ERC20 tokens representing WETH and WBTC
        // Each mock gets 1000 tokens minted to the deployer for testing
        ERC20Mock wethMock = new ERC20Mock("Wrapped Ether", "WETH", msg.sender, 1000e8);
        ERC20Mock wbtcMock = new ERC20Mock("Wrapped Bitcoin", "WBTC", msg.sender, 1000e8);
        
        vm.stopBroadcast();

        // Return configuration with all deployed mock addresses
        anvilNetworkConfig = NetworkConfig({
            wethUsdPriceFeed: address(ethUsdPriceFeed), // Mock ETH/USD price feed
            wbtcUsdPriceFeed: address(btcUsdPriceFeed), // Mock BTC/USD price feed
            weth: address(wethMock),                    // Mock WETH token
            wbtc: address(wbtcMock),                    // Mock WBTC token
            deployerKey: DEFAULT_ANVIL_PRIVATE_KEY      // Default Anvil key
        });
    }
}
