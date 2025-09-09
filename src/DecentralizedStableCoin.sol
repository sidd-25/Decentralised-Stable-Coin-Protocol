// SPDX-License-Identifier: MIT

// This is considered an Exogenous, Decentralized, Anchored (pegged), Crypto Collateralized low volitility coin

// Layout of Contract:
// version
// imports
// interfaces, libraries, contracts
// errors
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
// view & pure functions

pragma solidity 0.8.19;

import { ERC20Burnable, ERC20 } from "@openzeppelin/contracts/token/ERC20/extensions/ERC20Burnable.sol";
import { Ownable } from "@openzeppelin/contracts/access/Ownable.sol";

/**
 * @title DecentralizedStableCoin
 * @author Sid
 * @notice This contract implements a decentralized stablecoin (DSC) pegged to USD
 * @dev This ERC20 token is designed to maintain a 1:1 peg with USD through an algorithmic stability mechanism
 * 
 * Key Properties:
 * - Collateral: Exogenous (WETH & WBTC)
 * - Minting: Decentralized (Algorithmic)
 * - Stability: Anchored (Pegged to USD)
 * - Collateral Type: Cryptocurrency
 * 
 * This contract is designed to be owned and controlled exclusively by the DSCEngine contract.
 * Only the DSCEngine can mint and burn tokens, ensuring proper collateralization and stability.
 * 
 * @dev Inherits from:
 * - ERC20Burnable: Provides standard ERC20 functionality with burning capability
 * - Ownable: Restricts minting and burning to the contract owner (DSCEngine)
 */
contract DecentralizedStableCoin is ERC20Burnable, Ownable {
    ///////////////////
    // Errors
    ///////////////////
    
    /// @notice Thrown when attempting to mint, burn, or transfer zero tokens
    error DecentralizedStableCoin__AmountMustBeMoreThanZero();
    
    /// @notice Thrown when attempting to burn more tokens than the user's balance
    error DecentralizedStableCoin__BurnAmountExceedsBalance();
    
    /// @notice Thrown when attempting to mint tokens to the zero address
    error DecentralizedStableCoin__NotZeroAddress();

    ///////////////////
    // Constructor
    ///////////////////
    
    /**
     * @notice Initializes the DecentralizedStableCoin contract
     * @dev Creates an ERC20 token with name "DecentralizedStableCoin" and symbol "DSC"
     * @dev The deployer becomes the initial owner, but ownership should be transferred to DSCEngine
     * 
     * Note: In future versions of OpenZeppelin contracts, Ownable requires an explicit owner address:
     * constructor() ERC20("DecentralizedStableCoin", "DSC") Ownable(0xf39Fd6e51aad88F6F4ce6aB8827279cffFb92266) {}
     * Reference: https://github.com/OpenZeppelin/openzeppelin-contracts/commit/13d5e0466a9855e9305119ed383e54fc913fdc60
     */
    constructor() ERC20("DecentralizedStableCoin", "DSC") { }

    ///////////////////
    // External Functions
    ///////////////////
    
    /**
     * @notice Burns DSC tokens from the owner's balance
     * @dev Only the contract owner (DSCEngine) can burn tokens
     * @dev This function is used when users redeem their collateral
     * @param _amount The amount of DSC tokens to burn (in wei)
     * @custom:throws DecentralizedStableCoin__AmountMustBeMoreThanZero if _amount is zero
     * @custom:throws DecentralizedStableCoin__BurnAmountExceedsBalance if _amount exceeds balance
     * 
     * Requirements:
     * - Amount must be greater than zero
     * - Owner must have sufficient balance to burn
     * - Only callable by the contract owner (DSCEngine)
     */
    function burn(uint256 _amount) public override onlyOwner {
        uint256 balance = balanceOf(msg.sender);
        if (_amount <= 0) {
            revert DecentralizedStableCoin__AmountMustBeMoreThanZero();
        }
        if (balance < _amount) {
            revert DecentralizedStableCoin__BurnAmountExceedsBalance();
        }
        super.burn(_amount);
    }

    /**
     * @notice Mints new DSC tokens to a specified address
     * @dev Only the contract owner (DSCEngine) can mint tokens
     * @dev This function is used when users deposit collateral and want to mint DSC
     * @param _to The address to mint tokens to
     * @param _amount The amount of DSC tokens to mint (in wei)
     * @return success Returns true if minting was successful
     * @custom:throws DecentralizedStableCoin__NotZeroAddress if _to is the zero address
     * @custom:throws DecentralizedStableCoin__AmountMustBeMoreThanZero if _amount is zero
     * 
     * Requirements:
     * - Recipient address cannot be zero
     * - Amount must be greater than zero
     * - Only callable by the contract owner (DSCEngine)
     * - DSCEngine must ensure proper collateralization before calling this function
     */
    function mint(address _to, uint256 _amount) external onlyOwner returns (bool) {
        if (_to == address(0)) {
            revert DecentralizedStableCoin__NotZeroAddress();
        }
        if (_amount <= 0) {
            revert DecentralizedStableCoin__AmountMustBeMoreThanZero();
        }
        _mint(_to, _amount);
        return true;
    }
}
