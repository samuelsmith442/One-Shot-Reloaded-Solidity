// SPDX-License-Identifier: MIT
pragma solidity ^0.8.20;

import {ERC20} from "lib/openzeppelin-contracts/contracts/token/ERC20/ERC20.sol";
import {Ownable} from "lib/openzeppelin-contracts/contracts/access/Ownable.sol";

/**
 * @title CRED Token
 * @dev ERC20 token used for RapBattle protocol
 * Used for staking rewards and battle wagers
 */
contract CRED is ERC20, Ownable {
    // Addresses allowed to mint and burn CRED tokens
    mapping(address => bool) private _minters;

    /**
     * @dev Constructor that gives the msg.sender all of the initial supply
     */
    constructor() ERC20("Credibility Token", "CRED") Ownable(msg.sender) {
        _minters[msg.sender] = true;
    }

    /**
     * @dev Modifier to check if the caller is a minter
     */
    modifier onlyMinter() {
        require(_minters[msg.sender], "CRED: caller is not a minter");
        _;
    }

    /**
     * @dev Add a new minter
     * @param minter Address to be added as minter
     */
    function addMinter(address minter) external onlyOwner {
        require(minter != address(0), "CRED: minter is the zero address");
        _minters[minter] = true;
    }

    /**
     * @dev Remove a minter
     * @param minter Address to be removed as minter
     */
    function removeMinter(address minter) external onlyOwner {
        _minters[minter] = false;
    }

    /**
     * @dev Check if an address is a minter
     * @param account Address to check
     * @return bool True if the address is a minter
     */
    function isMinter(address account) external view returns (bool) {
        return _minters[account];
    }

    /**
     * @dev Mint new tokens
     * @param to Address to receive the minted tokens
     * @param amount Amount of tokens to mint
     */
    function mint(address to, uint256 amount) external onlyMinter {
        require(to != address(0), "CRED: mint to the zero address");
        _mint(to, amount);
    }

    /**
     * @dev Burn tokens
     * @param from Address to burn tokens from
     * @param amount Amount of tokens to burn
     */
    function burn(address from, uint256 amount) external onlyMinter {
        require(from != address(0), "CRED: burn from the zero address");
        _burn(from, amount);
    }
}
