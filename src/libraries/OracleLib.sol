// SPDX-License-Identifier: MIT
pragma solidity 0.8.19;

import { AggregatorV3Interface } from "@chainlink/contracts/src/v0.8/shared/interfaces/AggregatorV3Interface.sol";

/**
 * @title OracleLib
 * @author Sid
 * @notice Library for secure Chainlink oracle price feed interactions
 * @dev This library provides safety mechanisms for Chainlink price feeds, specifically checking for stale data
 * 
 * Security Features:
 * - Validates price feed freshness (3-hour timeout)
 * - Checks for incomplete rounds
 * - Fails-safe by reverting on stale data
 * 
 * Design Philosophy:
 * If price data becomes stale, the entire DSCEngine will freeze operations rather than using
 * potentially incorrect prices. This is a deliberate security measure to protect user funds.
 * 
 * @dev This library extends AggregatorV3Interface with additional safety checks
 */
library OracleLib {
    ///////////////////
    // Errors
    ///////////////////
    
    /// @notice Thrown when price feed data is stale or incomplete
    error OracleLib__StalePrice();

    ///////////////////
    // Constants
    ///////////////////
    
    /// @notice Maximum time allowed since last price update (3 hours)
    /// @dev If price hasn't been updated within this timeframe, it's considered stale
    uint256 private constant TIMEOUT = 3 hours;

    ///////////////////
    // External Functions
    ///////////////////
    
    /**
     * @notice Retrieves the latest round data from Chainlink with staleness checks
     * @dev This function wraps Chainlink's latestRoundData() with additional safety validations
     * @param chainlinkFeed The Chainlink price feed aggregator interface
     * @return roundId The round ID of the latest price update
     * @return answer The latest price from the oracle (with 8 decimals for most USD pairs)
     * @return startedAt Timestamp when the round started
     * @return updatedAt Timestamp when the round was last updated  
     * @return answeredInRound The round ID in which the answer was computed
     * @custom:throws OracleLib__StalePrice if price data is stale or incomplete
     * 
     * Safety Checks:
     * 1. Ensures updatedAt is not zero (price feed is active)
     * 2. Validates answeredInRound >= roundId (round is complete)
     * 3. Checks that price was updated within TIMEOUT period (3 hours)
     * 
     * @dev Gas optimization: This function is marked as public to allow both external calls
     * and internal usage within the DSCEngine contract
     */
    function staleCheckLatestRoundData(AggregatorV3Interface chainlinkFeed)
        public
        view
        returns (uint80, int256, uint256, uint256, uint80)
    {
        (uint80 roundId, int256 answer, uint256 startedAt, uint256 updatedAt, uint80 answeredInRound) =
            chainlinkFeed.latestRoundData();

        // Check if the price feed is active and the round is complete
        if (updatedAt == 0 || answeredInRound < roundId) {
            revert OracleLib__StalePrice();
        }
        
        // Calculate time elapsed since last update
        uint256 secondsSince = block.timestamp - updatedAt;
        
        // Revert if price data is older than the timeout period
        if (secondsSince > TIMEOUT) revert OracleLib__StalePrice();

        return (roundId, answer, startedAt, updatedAt, answeredInRound);
    }

    /**
     * @notice Returns the timeout duration for price staleness checks
     * @dev This is a pure function that returns the constant TIMEOUT value
     * @return timeout The timeout duration in seconds (3 hours = 10800 seconds)
     * 
     * @dev This function exists for external contracts that need to know the timeout value
     * for their own calculations or validations
     * @dev The chainlinkFeed parameter is unused but kept for interface compatibility
     */
    function getTimeout(AggregatorV3Interface /* chainlinkFeed */ ) public pure returns (uint256) {
        return TIMEOUT;
    }
}
