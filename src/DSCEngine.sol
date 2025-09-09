// Layout of Contract:
// version
// imports
// errors
// interfaces, libraries, contracts
// Type declarations
// State variables
// Events
// Modifiers
// Functions

// Layout of Functions:
// constructor
// receive function (if exists)
// fallback function (if exists)
// external
// public
// internal
// private
// internal & private view & pure functions
// external & public view & pure functions

// SPDX-License-Identifier: MIT

pragma solidity 0.8.19;

import { OracleLib, AggregatorV3Interface } from "./libraries/OracleLib.sol";
// The correct path for ReentrancyGuard in latest Openzeppelin contracts is
//"import {ReentrancyGuard} from "@openzeppelin/contracts/utils/ReentrancyGuard.sol";
import { ReentrancyGuard } from "@openzeppelin/contracts/security/ReentrancyGuard.sol";
import { IERC20 } from "@openzeppelin/contracts/token/ERC20/IERC20.sol";
import { DecentralizedStableCoin } from "./DecentralizedStableCoin.sol";

/**
 * @title DSCEngine
 * @author Sid
 * @notice Core engine contract for the Decentralized Stablecoin (DSC) protocol
 * @dev This contract manages all collateral operations, minting/burning of DSC tokens, and liquidations
 * 
 * PROTOCOL OVERVIEW:
 * The DSC system maintains a USD-pegged stablecoin through over-collateralization with crypto assets.
 * 
 * Key Properties:
 * - Exogenously Collateralized (WETH & WBTC)
 * - Dollar Pegged (1 DSC = $1 USD)
 * - Algorithmically Stable (no governance)
 * - Over-collateralized (200% minimum ratio)
 * 
 * ARCHITECTURE INSPIRATION:
 * Similar to MakerDAO's DAI but simplified:
 * - No governance tokens or fees
 * - Only WETH and WBTC as collateral
 * - Automated liquidation system
 * - Chainlink price feeds for oracle data
 * 
 * SECURITY MODEL:
 * The protocol maintains solvency by enforcing that the total USD value of all collateral
 * is always greater than the total USD value of all minted DSC tokens.
 * 
 * LIQUIDATION MECHANISM:
 * Users with health factors below 1.0 can be liquidated by anyone, providing a 10% bonus
 * to liquidators as incentive to maintain system health.
 * 
 * @dev This contract uses OpenZeppelin's ReentrancyGuard for protection against reentrancy attacks
 * @dev All price data is validated through the OracleLib for staleness protection
 */
contract DSCEngine is ReentrancyGuard {
    ///////////////////
    // Errors
    ///////////////////
    
    /// @notice Thrown when token and price feed arrays have different lengths during construction
    error DSCEngine__TokenAddressesAndPriceFeedAddressesAmountsDontMatch();
    
    /// @notice Thrown when a function parameter is zero but should be greater than zero
    error DSCEngine__NeedsMoreThanZero();
    
    /// @notice Thrown when attempting to use a token that's not supported as collateral
    /// @param token The address of the unsupported token
    error DSCEngine__TokenNotAllowed(address token);
    
    /// @notice Thrown when an ERC20 token transfer or transferFrom operation fails
    error DSCEngine__TransferFailed();
    
    /// @notice Thrown when an operation would break the user's health factor below the minimum threshold
    /// @param healthFactorValue The current health factor that would be broken
    error DSCEngine__BreaksHealthFactor(uint256 healthFactorValue);
    
    /// @notice Thrown when DSC minting fails in the DecentralizedStableCoin contract
    error DSCEngine__MintFailed();
    
    /// @notice Thrown when attempting to liquidate a user whose health factor is above the minimum
    error DSCEngine__HealthFactorOk();
    
    /// @notice Thrown when a liquidation doesn't improve the user's health factor
    error DSCEngine__HealthFactorNotImproved();

    ///////////////////
    // Types
    ///////////////////
    using OracleLib for AggregatorV3Interface;

    ///////////////////
    // State Variables
    ///////////////////
    
    /// @notice The DecentralizedStableCoin contract that this engine controls
    /// @dev This engine is the owner of the DSC contract and can mint/burn tokens
    DecentralizedStableCoin private immutable i_dsc;

    ///////////////////
    // Constants
    ///////////////////
    
    /// @notice Liquidation threshold percentage (50% = 200% over-collateralization required)
    /// @dev Users must maintain collateral worth at least 200% of their minted DSC value
    uint256 private constant LIQUIDATION_THRESHOLD = 50;
    
    /// @notice Bonus percentage given to liquidators (10% discount on collateral)
    /// @dev Liquidators receive 110% worth of collateral for every 100% of debt they cover
    uint256 private constant LIQUIDATION_BONUS = 10;
    
    /// @notice Precision factor for liquidation calculations (100 = 100%)
    /// @dev Used to calculate percentages: (value * percentage) / LIQUIDATION_PRECISION
    uint256 private constant LIQUIDATION_PRECISION = 100;
    
    /// @notice Minimum health factor required to avoid liquidation (1.0 in 18 decimal format)
    /// @dev Health factor below this value makes a position eligible for liquidation
    uint256 private constant MIN_HEALTH_FACTOR = 1e18;
    
    /// @notice Standard precision for calculations (18 decimals)
    /// @dev Used for internal calculations to maintain precision
    uint256 private constant PRECISION = 1e18;
    
    /// @notice Additional precision factor for Chainlink price feeds (10 decimals)
    /// @dev Chainlink returns prices with 8 decimals, we add 10 more to reach 18 total
    uint256 private constant ADDITIONAL_FEED_PRECISION = 1e10;
    
    /// @notice Chainlink price feed precision (8 decimals)
    /// @dev Most Chainlink USD price pairs return prices with 8 decimal places
    uint256 private constant FEED_PRECISION = 1e8;

    ///////////////////
    // Storage Variables
    ///////////////////
    
    /// @notice Maps collateral token addresses to their corresponding Chainlink price feed addresses
    /// @dev Used to fetch USD prices for collateral valuation
    mapping(address collateralToken => address priceFeed) private s_priceFeeds;
    
    /// @notice Maps user addresses to their collateral balances for each token
    /// @dev Tracks how much of each collateral type each user has deposited
    mapping(address user => mapping(address collateralToken => uint256 amount)) private s_collateralDeposited;
    
    /// @notice Maps user addresses to the amount of DSC tokens they have minted
    /// @dev Used to track user debt and calculate health factors
    mapping(address user => uint256 amount) private s_DSCMinted;
    
    /// @notice Array of all supported collateral token addresses
    /// @dev Used for iterating through all collateral types when calculating total collateral value
    /// @dev Could be made immutable if we fix the number of supported tokens at deployment
    address[] private s_collateralTokens;

    ///////////////////
    // Events
    ///////////////////
    
    /// @notice Emitted when a user deposits collateral
    /// @param user The address of the user depositing collateral
    /// @param token The address of the collateral token being deposited
    /// @param amount The amount of collateral deposited (in token's native decimals)
    event CollateralDeposited(address indexed user, address indexed token, uint256 indexed amount);
    
    /// @notice Emitted when collateral is redeemed (either by user withdrawal or liquidation)
    /// @param redeemFrom The address whose collateral is being redeemed
    /// @param redeemTo The address receiving the redeemed collateral
    /// @param token The address of the collateral token being redeemed
    /// @param amount The amount of collateral redeemed (in token's native decimals)
    /// @dev If redeemFrom != redeemTo, this indicates a liquidation event
    event CollateralRedeemed(address indexed redeemFrom, address indexed redeemTo, address token, uint256 amount);

    ///////////////////
    // Modifiers
    ///////////////////
    
    /**
     * @notice Ensures that a given amount is greater than zero
     * @dev Used to validate input parameters across multiple functions
     * @param amount The amount to validate
     * @custom:throws DSCEngine__NeedsMoreThanZero if amount is zero
     */
    modifier moreThanZero(uint256 amount) {
        if (amount == 0) {
            revert DSCEngine__NeedsMoreThanZero();
        }
        _;
    }

    /**
     * @notice Ensures that a token is supported as collateral
     * @dev Checks if the token has a corresponding price feed configured
     * @param token The token address to validate
     * @custom:throws DSCEngine__TokenNotAllowed if token is not supported
     */
    modifier isAllowedToken(address token) {
        if (s_priceFeeds[token] == address(0)) {
            revert DSCEngine__TokenNotAllowed(token);
        }
        _;
    }

    ///////////////////
    // Constructor
    ///////////////////
    
    /**
     * @notice Initializes the DSCEngine with supported collateral tokens and their price feeds
     * @dev Sets up the mapping between collateral tokens and their Chainlink price feeds
     * @param tokenAddresses Array of collateral token contract addresses (e.g., WETH, WBTC)
     * @param priceFeedAddresses Array of Chainlink price feed addresses corresponding to the tokens
     * @param dscAddress Address of the DecentralizedStableCoin contract that this engine will control
     * @custom:throws DSCEngine__TokenAddressesAndPriceFeedAddressesAmountsDontMatch if array lengths don't match
     * 
     * Requirements:
     * - tokenAddresses and priceFeedAddresses arrays must have the same length
     * - Each price feed must be a valid Chainlink USD pair (e.g., ETH/USD, BTC/USD)
     * - dscAddress must be a valid DecentralizedStableCoin contract
     * 
     * @dev The constructor performs the following operations:
     * 1. Validates that token and price feed arrays have matching lengths
     * 2. Maps each token to its corresponding price feed
     * 3. Adds each token to the collateral tokens array for iteration
     * 4. Sets the DSC contract reference for minting/burning operations
     */
    constructor(address[] memory tokenAddresses, address[] memory priceFeedAddresses, address dscAddress) {
        // Validate that we have matching arrays for tokens and price feeds
        if (tokenAddresses.length != priceFeedAddresses.length) {
            revert DSCEngine__TokenAddressesAndPriceFeedAddressesAmountsDontMatch();
        }
        
        // Set up price feed mappings for each supported collateral token
        // These feeds should be USD pairs (e.g., ETH/USD, BTC/USD)
        for (uint256 i = 0; i < tokenAddresses.length; i++) {
            s_priceFeeds[tokenAddresses[i]] = priceFeedAddresses[i];
            s_collateralTokens.push(tokenAddresses[i]);
        }
        
        // Store reference to the DSC token contract
        i_dsc = DecentralizedStableCoin(dscAddress);
    }

    ///////////////////
    // External Functions
    ///////////////////
    
    /**
     * @notice Deposits collateral and mints DSC tokens in a single transaction
     * @dev This is a convenience function that combines two operations atomically
     * @param tokenCollateralAddress The ERC20 token address of the collateral being deposited
     * @param amountCollateral The amount of collateral to deposit (in token's native decimals)
     * @param amountDscToMint The amount of DSC tokens to mint (in wei)
     * 
     * Process Flow:
     * 1. Deposits the specified amount of collateral
     * 2. Mints the requested amount of DSC tokens
     * 3. Validates that the resulting health factor remains above minimum threshold
     * 
     * Requirements:
     * - User must have approved this contract to spend the collateral tokens
     * - Collateral token must be supported (have a price feed)
     * - Final health factor must be >= MIN_HEALTH_FACTOR (1.0)
     * - All standard deposit and mint requirements apply
     * 
     * @dev This function is more gas-efficient than calling deposit and mint separately
     * @dev Uses the same validation and security checks as individual functions
     */
    function depositCollateralAndMintDsc(
        address tokenCollateralAddress,
        uint256 amountCollateral,
        uint256 amountDscToMint
    )
        external
    {
        depositCollateral(tokenCollateralAddress, amountCollateral);
        mintDsc(amountDscToMint);
    }

    /*
     * @param tokenCollateralAddress: The ERC20 token address of the collateral you're withdrawing
     * @param amountCollateral: The amount of collateral you're withdrawing
     * @param amountDscToBurn: The amount of DSC you want to burn
     * @notice This function will withdraw your collateral and burn DSC in one transaction
     */
    function redeemCollateralForDsc(
        address tokenCollateralAddress,
        uint256 amountCollateral,
        uint256 amountDscToBurn
    )
        external
        moreThanZero(amountCollateral)
        isAllowedToken(tokenCollateralAddress)
    {
        _burnDsc(amountDscToBurn, msg.sender, msg.sender);
        _redeemCollateral(tokenCollateralAddress, amountCollateral, msg.sender, msg.sender);
        _revertIfHealthFactorIsBroken(msg.sender);
    }

    /*
     * @param tokenCollateralAddress: The ERC20 token address of the collateral you're redeeming
     * @param amountCollateral: The amount of collateral you're redeeming
     * @notice This function will redeem your collateral.
     * @notice If you have DSC minted, you will not be able to redeem until you burn your DSC
     */
    function redeemCollateral(
        address tokenCollateralAddress,
        uint256 amountCollateral
    )
        external
        moreThanZero(amountCollateral)
        nonReentrant
        isAllowedToken(tokenCollateralAddress)
    {
        _redeemCollateral(tokenCollateralAddress, amountCollateral, msg.sender, msg.sender);
        _revertIfHealthFactorIsBroken(msg.sender);
    }

    /*
     * @notice careful! You'll burn your DSC here! Make sure you want to do this...
     * @dev you might want to use this if you're nervous you might get liquidated and want to just burn
     * your DSC but keep your collateral in.
     */
    function burnDsc(uint256 amount) external moreThanZero(amount) {
        _burnDsc(amount, msg.sender, msg.sender);
        _revertIfHealthFactorIsBroken(msg.sender); // I don't think this would ever hit...
    }

    /*
     * @param collateral: The ERC20 token address of the collateral you're using to make the protocol solvent again.
     * This is collateral that you're going to take from the user who is insolvent.
     * In return, you have to burn your DSC to pay off their debt, but you don't pay off your own.
     * @param user: The user who is insolvent. They have to have a _healthFactor below MIN_HEALTH_FACTOR
     * @param debtToCover: The amount of DSC you want to burn to cover the user's debt.
     *
     * @notice: You can partially liquidate a user.
     * @notice: You will get a 10% LIQUIDATION_BONUS for taking the users funds.
    * @notice: This function working assumes that the protocol will be roughly 150% overcollateralized in order for this
    to work.
    * @notice: A known bug would be if the protocol was only 100% collateralized, we wouldn't be able to liquidate
    anyone.
     * For example, if the price of the collateral plummeted before anyone could be liquidated.
     */
    function liquidate(
        address collateral,
        address user,
        uint256 debtToCover
    )
        external
        isAllowedToken(collateral)
        moreThanZero(debtToCover)
        nonReentrant
    {
        uint256 startingUserHealthFactor = _healthFactor(user);
        if (startingUserHealthFactor >= MIN_HEALTH_FACTOR) {
            revert DSCEngine__HealthFactorOk();
        }
        // If covering 100 DSC, we need to $100 of collateral
        uint256 tokenAmountFromDebtCovered = getTokenAmountFromUsd(collateral, debtToCover);
        // And give them a 10% bonus
        // So we are giving the liquidator $110 of WETH for 100 DSC
        // We should implement a feature to liquidate in the event the protocol is insolvent
        // And sweep extra amounts into a treasury
        uint256 bonusCollateral = (tokenAmountFromDebtCovered * LIQUIDATION_BONUS) / LIQUIDATION_PRECISION;
        // Burn DSC equal to debtToCover
        // Figure out how much collateral to recover based on how much burnt
        _redeemCollateral(collateral, tokenAmountFromDebtCovered + bonusCollateral, user, msg.sender);
        _burnDsc(debtToCover, user, msg.sender);

        uint256 endingUserHealthFactor = _healthFactor(user);
        // This conditional should never hit, but just in case
        if (endingUserHealthFactor <= startingUserHealthFactor) {
            revert DSCEngine__HealthFactorNotImproved();
        }
        _revertIfHealthFactorIsBroken(msg.sender);
    }

    ///////////////////
    // Public Functions
    ///////////////////
    /*
     * @param amountDscToMint: The amount of DSC you want to mint
     * You can only mint DSC if you have enough collateral
     */
    function mintDsc(uint256 amountDscToMint) public moreThanZero(amountDscToMint) nonReentrant {
        s_DSCMinted[msg.sender] += amountDscToMint;
        _revertIfHealthFactorIsBroken(msg.sender);
        bool minted = i_dsc.mint(msg.sender, amountDscToMint);

        if (minted != true) {
            revert DSCEngine__MintFailed();
        }
    }

    /*
     * @param tokenCollateralAddress: The ERC20 token address of the collateral you're depositing
     * @param amountCollateral: The amount of collateral you're depositing
     */
    function depositCollateral(
        address tokenCollateralAddress,
        uint256 amountCollateral
    )
        public
        moreThanZero(amountCollateral)
        nonReentrant
        isAllowedToken(tokenCollateralAddress)
    {
        s_collateralDeposited[msg.sender][tokenCollateralAddress] += amountCollateral;
        emit CollateralDeposited(msg.sender, tokenCollateralAddress, amountCollateral);
        bool success = IERC20(tokenCollateralAddress).transferFrom(msg.sender, address(this), amountCollateral);
        if (!success) {
            revert DSCEngine__TransferFailed();
        }
    }

    ///////////////////
    // Private Functions
    ///////////////////
    function _redeemCollateral(
        address tokenCollateralAddress,
        uint256 amountCollateral,
        address from,
        address to
    )
        private
    {
        s_collateralDeposited[from][tokenCollateralAddress] -= amountCollateral;
        emit CollateralRedeemed(from, to, tokenCollateralAddress, amountCollateral);
        bool success = IERC20(tokenCollateralAddress).transfer(to, amountCollateral);
        if (!success) {
            revert DSCEngine__TransferFailed();
        }
    }

    function _burnDsc(uint256 amountDscToBurn, address onBehalfOf, address dscFrom) private {
        s_DSCMinted[onBehalfOf] -= amountDscToBurn;

        bool success = i_dsc.transferFrom(dscFrom, address(this), amountDscToBurn);
        // This conditional is hypothetically unreachable
        if (!success) {
            revert DSCEngine__TransferFailed();
        }
        i_dsc.burn(amountDscToBurn);
    }

    //////////////////////////////
    // Private & Internal View & Pure Functions
    //////////////////////////////

    function _getAccountInformation(address user)
        private
        view
        returns (uint256 totalDscMinted, uint256 collateralValueInUsd)
    {
        totalDscMinted = s_DSCMinted[user];
        collateralValueInUsd = getAccountCollateralValue(user);
    }

    function _healthFactor(address user) private view returns (uint256) {
        (uint256 totalDscMinted, uint256 collateralValueInUsd) = _getAccountInformation(user);
        return _calculateHealthFactor(totalDscMinted, collateralValueInUsd);
    }

    function _getUsdValue(address token, uint256 amount) private view returns (uint256) {
        AggregatorV3Interface priceFeed = AggregatorV3Interface(s_priceFeeds[token]);
        (, int256 price,,,) = priceFeed.staleCheckLatestRoundData();
        // 1 ETH = 1000 USD
        // The returned value from Chainlink will be 1000 * 1e8
        // Most USD pairs have 8 decimals, so we will just pretend they all do
        // We want to have everything in terms of WEI, so we add 10 zeros at the end
        return ((uint256(price) * ADDITIONAL_FEED_PRECISION) * amount) / PRECISION;
    }

    function _calculateHealthFactor(
        uint256 totalDscMinted,
        uint256 collateralValueInUsd
    )
        internal
        pure
        returns (uint256)
    {
        if (totalDscMinted == 0) return type(uint256).max;
        uint256 collateralAdjustedForThreshold = (collateralValueInUsd * LIQUIDATION_THRESHOLD) / LIQUIDATION_PRECISION;
        return (collateralAdjustedForThreshold * PRECISION) / totalDscMinted;
    }

    function _revertIfHealthFactorIsBroken(address user) internal view {
        uint256 userHealthFactor = _healthFactor(user);
        if (userHealthFactor < MIN_HEALTH_FACTOR) {
            revert DSCEngine__BreaksHealthFactor(userHealthFactor);
        }
    }

    ////////////////////////////////////////////////////////////////////////////
    ////////////////////////////////////////////////////////////////////////////
    // External & Public View & Pure Functions
    ////////////////////////////////////////////////////////////////////////////
    ////////////////////////////////////////////////////////////////////////////
    function calculateHealthFactor(
        uint256 totalDscMinted,
        uint256 collateralValueInUsd
    )
        external
        pure
        returns (uint256)
    {
        return _calculateHealthFactor(totalDscMinted, collateralValueInUsd);
    }

    function getAccountInformation(address user)
        external
        view
        returns (uint256 totalDscMinted, uint256 collateralValueInUsd)
    {
        return _getAccountInformation(user);
    }

    function getUsdValue(
        address token,
        uint256 amount // in WEI
    )
        external
        view
        returns (uint256)
    {
        return _getUsdValue(token, amount);
    }

    function getCollateralBalanceOfUser(address user, address token) external view returns (uint256) {
        return s_collateralDeposited[user][token];
    }

    function getAccountCollateralValue(address user) public view returns (uint256 totalCollateralValueInUsd) {
        for (uint256 index = 0; index < s_collateralTokens.length; index++) {
            address token = s_collateralTokens[index];
            uint256 amount = s_collateralDeposited[user][token];
            totalCollateralValueInUsd += _getUsdValue(token, amount);
        }
        return totalCollateralValueInUsd;
    }

    function getTokenAmountFromUsd(address token, uint256 usdAmountInWei) public view returns (uint256) {
        AggregatorV3Interface priceFeed = AggregatorV3Interface(s_priceFeeds[token]);
        (, int256 price,,,) = priceFeed.staleCheckLatestRoundData();
        // $100e18 USD Debt
        // 1 ETH = 2000 USD
        // The returned value from Chainlink will be 2000 * 1e8
        // Most USD pairs have 8 decimals, so we will just pretend they all do
        return ((usdAmountInWei * PRECISION) / (uint256(price) * ADDITIONAL_FEED_PRECISION));
    }

    function getPrecision() external pure returns (uint256) {
        return PRECISION;
    }

    function getAdditionalFeedPrecision() external pure returns (uint256) {
        return ADDITIONAL_FEED_PRECISION;
    }

    function getLiquidationThreshold() external pure returns (uint256) {
        return LIQUIDATION_THRESHOLD;
    }

    function getLiquidationBonus() external pure returns (uint256) {
        return LIQUIDATION_BONUS;
    }

    function getLiquidationPrecision() external pure returns (uint256) {
        return LIQUIDATION_PRECISION;
    }

    function getMinHealthFactor() external pure returns (uint256) {
        return MIN_HEALTH_FACTOR;
    }

    function getCollateralTokens() external view returns (address[] memory) {
        return s_collateralTokens;
    }

    function getDsc() external view returns (address) {
        return address(i_dsc);
    }

    function getCollateralTokenPriceFeed(address token) external view returns (address) {
        return s_priceFeeds[token];
    }

    function getHealthFactor(address user) external view returns (uint256) {
        return _healthFactor(user);
    }
}
