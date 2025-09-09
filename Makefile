-include .env

# ================================================================
# DECENTRALIZED STABLECOIN PROTOCOL - MAKEFILE
# ================================================================
# Professional build automation for DSC protocol development
# Author: Sid
# ================================================================

.PHONY: all test clean deploy fund help install snapshot format anvil coverage security lint

# Default Anvil private key (first account from default mnemonic)
# WARNING: Never use this key in production environments
DEFAULT_ANVIL_KEY := 0xac0974bec39a17e36ba4a6b4d238ff944bacb478cbed5efcae784d7bf4f2ff80

# ================================================================
# HELP & DOCUMENTATION
# ================================================================

help:
	@echo ""
	@echo "🏦 DECENTRALIZED STABLECOIN PROTOCOL - Build Commands"
	@echo "================================================================"
	@echo ""
	@echo "📋 SETUP & INSTALLATION:"
	@echo "  make install          Install all dependencies"
	@echo "  make build            Compile all contracts"
	@echo "  make clean            Clean build artifacts"
	@echo ""
	@echo "🧪 TESTING & ANALYSIS:"
	@echo "  make test             Run all tests"
	@echo "  make coverage         Generate test coverage report"
	@echo "  make snapshot         Generate gas usage snapshot"
	@echo "  make security         Run security analysis with Slither"
	@echo ""
	@echo "🚀 DEPLOYMENT:"
	@echo "  make anvil            Start local Anvil blockchain"
	@echo "  make deploy           Deploy to Anvil (local)"
	@echo "  make deploy-sepolia   Deploy to Sepolia testnet"
	@echo ""
	@echo "🛠️  DEVELOPMENT:"
	@echo "  make format           Format code with forge fmt"
	@echo "  make lint             Check code formatting"
	@echo ""
	@echo "📖 EXAMPLES:"
	@echo "  make deploy ARGS=\"--network sepolia\""
	@echo "  make test ARGS=\"--match-path test/unit/DSCEngineTest.t.sol\""
	@echo ""
	@echo "🔗 For more information, see README.md"
	@echo ""

# ================================================================
# MAIN TARGETS
# ================================================================

all: clean remove install update build
	@echo "✅ Complete setup finished!"

# ================================================================
# SETUP & INSTALLATION
# ================================================================

# Clean build artifacts and cache
clean:
	@echo "🧹 Cleaning build artifacts..."
	forge clean

# Remove git modules (use with caution)
remove:
	@echo "🗑️  Removing git modules..."
	rm -rf .gitmodules && rm -rf .git/modules/* && rm -rf lib && touch .gitmodules && git add . && git commit -m "modules"

# Install all project dependencies
install:
	@echo "📦 Installing dependencies..."
	forge install cyfrin/foundry-devops@0.1.0 --no-commit
	forge install smartcontractkit/chainlink-brownie-contracts@0.6.1 --no-commit
	forge install foundry-rs/forge-std@v1.5.3 --no-commit
	forge install openzeppelin/openzeppelin-contracts@v4.8.3 --no-commit
	@echo "✅ Dependencies installed successfully!"

# Update all dependencies to latest versions
update:
	@echo "🔄 Updating dependencies..."
	forge update

# Compile all smart contracts
build:
	@echo "🔨 Building contracts..."
	forge build
	@echo "✅ Build completed successfully!"

# ================================================================
# TESTING & ANALYSIS
# ================================================================

# Run all tests
test:
	@echo "🧪 Running tests..."
	forge test

# Generate detailed coverage report
coverage:
	@echo "📊 Generating coverage report..."
	forge coverage --report debug > coverage-report.txt
	@echo "✅ Coverage report saved to coverage-report.txt"

# Generate gas usage snapshot
snapshot:
	@echo "⛽ Generating gas snapshot..."
	forge snapshot
	@echo "✅ Gas snapshot updated!"

# Run security analysis with Slither
security:
	@echo "🛡️  Running security analysis..."
	slither . --config-file slither.config.json
	@echo "✅ Security analysis completed!"

# ================================================================
# DEVELOPMENT TOOLS
# ================================================================

# Format code using Foundry's formatter
format:
	@echo "🎨 Formatting code..."
	forge fmt
	@echo "✅ Code formatted successfully!"

# Check code formatting without making changes
lint:
	@echo "🔍 Checking code formatting..."
	forge fmt --check

# Start local Anvil blockchain for development
anvil:
	@echo "🚀 Starting Anvil blockchain..."
	@echo "📝 Using mnemonic: 'test test test test test test test test test test test junk'"
	@echo "🔑 Default private key: $(DEFAULT_ANVIL_KEY)"
	anvil -m 'test test test test test test test test test test test junk' --steps-tracing --block-time 1

# ================================================================
# DEPLOYMENT
# ================================================================

# Network configuration for deployments
NETWORK_ARGS := --rpc-url http://localhost:8545 --private-key $(DEFAULT_ANVIL_KEY) --broadcast

# Override network args for Sepolia if specified
ifeq ($(findstring --network sepolia,$(ARGS)),--network sepolia)
	NETWORK_ARGS := --rpc-url $(SEPOLIA_RPC_URL) --private-key $(PRIVATE_KEY) --broadcast --verify --etherscan-api-key $(ETHERSCAN_API_KEY) -vvvv
endif

# Deploy to current network (Anvil by default)
deploy:
	@echo "🚀 Deploying DSC Protocol..."
	@echo "📍 Network: $(if $(findstring sepolia,$(ARGS)),Sepolia Testnet,Anvil Local)"
	@forge script script/DeployDSC.s.sol:DeployDSC $(NETWORK_ARGS)
	@echo "✅ Deployment completed!"

# Deploy specifically to Sepolia testnet
deploy-sepolia:
	@echo "🚀 Deploying to Sepolia testnet..."
	@make deploy ARGS="--network sepolia"

# ================================================================
# UTILITY TARGETS
# ================================================================

# Display current project status
status:
	@echo ""
	@echo "📊 PROJECT STATUS"
	@echo "=================================="
	@echo "📁 Project: Decentralized Stablecoin Protocol"
	@echo "👤 Author: Sid"
	@echo "🔧 Framework: Foundry"
	@echo "📝 Solidity: 0.8.19"
	@echo ""
	@echo "📈 Quick Stats:"
	@forge --version | head -1
	@echo "📦 Dependencies: $(shell ls lib | wc -l | tr -d ' ') installed"
	@echo "🧪 Test Files: $(shell find test -name "*.t.sol" | wc -l | tr -d ' ') files"
	@echo "📄 Contracts: $(shell find src -name "*.sol" | wc -l | tr -d ' ') files"
	@echo ""

# Quick development setup
dev-setup: install build test
	@echo ""
	@echo "🎉 DEVELOPMENT ENVIRONMENT READY!"
	@echo "=================================="
	@echo "✅ Dependencies installed"
	@echo "✅ Contracts compiled"  
	@echo "✅ Tests passed"
	@echo ""
	@echo "🚀 Next steps:"
	@echo "  1. make anvil          # Start local blockchain"
	@echo "  2. make deploy         # Deploy contracts"
	@echo "  3. make test           # Run tests anytime"
	@echo ""
