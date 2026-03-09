require("@nomicfoundation/hardhat-toolbox");
const path = require("path");

/** @type import('hardhat/config').HardhatUserConfig */
module.exports = {
  // Specifies the Solidity compiler version to use.
  solidity: "0.8.28",

  // Customizes the project paths.
  paths: {
    // This setting tells Hardhat where to place the compiled contract artifacts.
    // The path is resolved from the backend directory to the frontend directory.
    artifacts: path.resolve(__dirname, "../frontend/src/artifacts"),
  },

  // Defines the networks your project can be deployed to.
  networks: {
    // This is the default local development network that runs in memory.
    hardhat: {
      // It's a good practice to set a specific chain ID for the local network.
      // 1337 is a common choice to avoid conflicts with other networks.
      // MetaMask uses this ID to connect to your local blockchain instance.
      chainId: 1337 
    },
    // You could add other networks here for deployment, for example:
    // sepolia: {
    //   url: "YOUR_ALCHEMY_OR_INFURA_URL",
    //   accounts: ["YOUR_PRIVATE_KEY"]
    // }
  }
};
