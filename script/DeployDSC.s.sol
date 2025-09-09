// SPDX-License-Identifier: MIT
pragma solidity ^0.8.19;

import { Script } from "forge-std/Script.sol";
import { HelperConfig } from "./HelperConfig.s.sol";
import { DecentralizedStableCoin } from "../src/DecentralizedStableCoin.sol";
import { DSCEngine } from "../src/DSCEngine.sol";

/**
 * @title DeployDSC
 * @author Sid
 * @notice Deployment script for the Decentralized Stablecoin Protocol
 * @dev This script handles the deployment of both the DSC token and DSCEngine contracts
 * 
 * Deployment Process:
 * 1. Deploys HelperConfig to get network-specific configurations
 * 2. Retrieves collateral tokens and price feed addresses for the target network
 * 3. Deploys DecentralizedStableCoin contract
 * 4. Deploys DSCEngine with token/price feed mappings
 * 5. Transfers DSC ownership to the DSCEngine (critical security step)
 * 
 * Network Support:
 * - Local Anvil: Uses mock contracts for testing
 * - Sepolia Testnet: Uses real Chainlink price feeds and testnet tokens
 * - Easily extensible for mainnet and other networks
 * 
 * @dev This script uses Foundry's broadcast functionality for actual deployments
 * @dev The deployment is deterministic and can be verified on block explorers
 */
contract DeployDSC is Script {
    ///////////////////
    // State Variables
    ///////////////////
    
    /// @notice Array of collateral token addresses to be supported by the protocol
    /// @dev Populated during deployment with network-specific token addresses
    address[] public tokenAddresses;
    
    /// @notice Array of Chainlink price feed addresses corresponding to the collateral tokens
    /// @dev Must match the order of tokenAddresses array
    address[] public priceFeedAddresses;

    ///////////////////
    // Main Deployment Function
    ///////////////////
    
    /**
     * @notice Main deployment function that orchestrates the entire protocol deployment
     * @dev This function is called by `forge script` command
     * @return dsc The deployed DecentralizedStableCoin contract instance
     * @return dscEngine The deployed DSCEngine contract instance
     * @return helperConfig The HelperConfig contract instance used for network configuration
     * 
     * @dev Deployment Steps:
     * 1. Create HelperConfig to determine network-specific parameters
     * 2. Extract collateral tokens and price feeds from network config
     * 3. Deploy DSC token contract
     * 4. Deploy DSCEngine with proper token/price feed mappings
     * 5. Transfer DSC ownership to DSCEngine (enables minting/burning)
     * 
     * Security Note:
     * The ownership transfer is critical - without it, the DSCEngine cannot mint or burn tokens
     */
    function run() external returns (DecentralizedStableCoin, DSCEngine, HelperConfig) {
        // Deploy HelperConfig to get network-specific configurations
        // This includes mock contracts for local testing or real addresses for testnets/mainnet
        HelperConfig helperConfig = new HelperConfig();

        // Extract network configuration including tokens and price feeds
        (address wethUsdPriceFeed, address wbtcUsdPriceFeed, address weth, address wbtc, uint256 deployerKey) =
            helperConfig.activeNetworkConfig();
            
        // Set up arrays for DSCEngine constructor
        // Order matters: tokenAddresses[i] must correspond to priceFeedAddresses[i]
        tokenAddresses = [weth, wbtc];
        priceFeedAddresses = [wethUsdPriceFeed, wbtcUsdPriceFeed];

        // Begin broadcast transaction using the appropriate private key
        vm.startBroadcast(deployerKey);
        
        // Deploy the DSC token contract
        // Initially, the deployer is the owner, but this will be transferred to DSCEngine
        DecentralizedStableCoin dsc = new DecentralizedStableCoin();
        
        // Deploy the DSCEngine with collateral token and price feed mappings
        // This contract will manage all protocol operations
        DSCEngine dscEngine = new DSCEngine(tokenAddresses, priceFeedAddresses, address(dsc));
        
        // CRITICAL: Transfer DSC ownership to DSCEngine
        // This allows DSCEngine to mint and burn DSC tokens
        // Without this step, the protocol would be non-functional
        dsc.transferOwnership(address(dscEngine));
        
        // End broadcast transaction
        vm.stopBroadcast();
        
        return (dsc, dscEngine, helperConfig);
    }
}
