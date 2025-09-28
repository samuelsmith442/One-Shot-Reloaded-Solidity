// SPDX-License-Identifier: MIT
pragma solidity ^0.8.20;

import {Script, console} from "lib/forge-std/src/Script.sol";
import {CRED} from "../src/CRED.sol";
import {RapperNFT} from "../src/RapperNFT.sol";
import {RapperStaking} from "../src/RapperStaking.sol";
import {RapperBattle} from "../src/RapperBattle.sol";

/**
 * @title DeployRapBattle
 * @dev Script to deploy all RapBattle contracts
 */
contract DeployRapBattle is Script {
    function run() external {
        uint256 deployerPrivateKey = vm.envUint("PRIVATE_KEY");
        vm.startBroadcast(deployerPrivateKey);

        // Deploy CRED token
        CRED credToken = new CRED();
        console.log("CRED token deployed at:", address(credToken));

        // Deploy RapperNFT
        RapperNFT rapperNFT = new RapperNFT(
            "Rapper NFT",
            "RAPPER",
            "https://api.rapbattle.example/metadata/"
        );
        console.log("RapperNFT deployed at:", address(rapperNFT));

        // Deploy RapperStaking
        RapperStaking rapperStaking = new RapperStaking(
            address(rapperNFT),
            address(credToken)
        );
        console.log("RapperStaking deployed at:", address(rapperStaking));

        // Deploy RapperBattle
        RapperBattle rapperBattle = new RapperBattle(
            address(rapperNFT),
            address(credToken)
        );
        console.log("RapperBattle deployed at:", address(rapperBattle));

        // Set up permissions
        // Add RapperStaking and RapperBattle as minters for CRED token
        credToken.addMinter(address(rapperStaking));
        credToken.addMinter(address(rapperBattle));

        // Transfer ownership of RapperNFT to RapperStaking for vice reduction
        rapperNFT.transferOwnership(address(rapperStaking));

        vm.stopBroadcast();
    }
}
