// SPDX-License-Identifier: MIT
pragma solidity ^0.8.20;

import {ERC721} from "lib/openzeppelin-contracts/contracts/token/ERC721/ERC721.sol";
import {ERC721Enumerable} from "lib/openzeppelin-contracts/contracts/token/ERC721/extensions/ERC721Enumerable.sol";
import {Ownable} from "lib/openzeppelin-contracts/contracts/access/Ownable.sol";
import {Strings} from "lib/openzeppelin-contracts/contracts/utils/Strings.sol";

/**
 * @title RapperNFT
 * @dev ERC721 token representing Rappers in the RapBattle protocol
 * Each Rapper has stats (skill, vice, wins) that affect battle outcomes
 */
contract RapperNFT is ERC721Enumerable, Ownable {
    using Strings for uint256;

    // Rapper stats
    struct RapperStats {
        bool weak_knees;         // Negative trait (decreases after 1 day staked)
        bool heavy_arms;         // Negative trait (decreases after 2 days staked)
        bool spaghetti_sweater;  // Negative trait (decreases after 3 days staked)
        bool calm_and_ready;     // Positive trait (increases after 4 days staked)
        uint256 battles_won;     // Number of battles won
    }

    // Mapping from token ID to rapper stats
    mapping(uint256 => RapperStats) public rapperStats;

    // Base URI for token metadata
    string private _baseTokenURI;

    // Counter for token IDs
    uint256 private _nextTokenId;

    // Constants for rapper traits
    // These are not used in the current implementation but kept for future extensions

    // Mint price in ETH
    uint256 public mintPrice = 0.01 ether;

    // Events
    event RapperMinted(address indexed owner, uint256 indexed tokenId, uint256 skill, uint256 vice);
    event RapperStatsUpdated(uint256 indexed tokenId, uint256 skill, uint256 vice, uint256 wins);

    /**
     * @dev Constructor
     * @param name Name of the NFT collection
     * @param symbol Symbol of the NFT collection
     * @param baseTokenURI Base URI for token metadata
     */
    constructor(
        string memory name,
        string memory symbol,
        string memory baseTokenURI
    ) ERC721(name, symbol) Ownable(msg.sender) {
        _baseTokenURI = baseTokenURI;
        _nextTokenId = 1; // Start token IDs at 1
    }

    /**
     * @dev Mint a new Rapper NFT
     * @return tokenId The ID of the newly minted token
     */
    function mintRapper() external payable returns (uint256) {
        require(msg.value >= mintPrice, "RapperNFT: insufficient payment");
        
        uint256 tokenId = _nextTokenId++;
        
        // Initialize rapper stats with default values
        // In the original Move implementation, all rappers start with negative traits
        // and no positive traits
        rapperStats[tokenId] = RapperStats({
            weak_knees: true,
            heavy_arms: true,
            spaghetti_sweater: true,
            calm_and_ready: false,
            battles_won: 0
        });
        
        // Mint the token
        _mint(msg.sender, tokenId);
        
        // Update the event to match our new stats structure
        emit RapperMinted(msg.sender, tokenId, 0, 0); // Keeping event signature for compatibility
        
        return tokenId;
    }

    /**
     * @dev Update rapper stats (only callable by owner or authorized contracts)
     * @param tokenId Token ID of the rapper
     * @param weak_knees New weak_knees value
     * @param heavy_arms New heavy_arms value
     * @param spaghetti_sweater New spaghetti_sweater value
     * @param calm_and_ready New calm_and_ready value
     * @param battles_won New battles_won value
     */
    function updateRapperStats(
        uint256 tokenId,
        bool weak_knees,
        bool heavy_arms,
        bool spaghetti_sweater,
        bool calm_and_ready,
        uint256 battles_won
    ) external onlyOwner {
        require(_exists(tokenId), "RapperNFT: token does not exist");
        
        rapperStats[tokenId].weak_knees = weak_knees;
        rapperStats[tokenId].heavy_arms = heavy_arms;
        rapperStats[tokenId].spaghetti_sweater = spaghetti_sweater;
        rapperStats[tokenId].calm_and_ready = calm_and_ready;
        rapperStats[tokenId].battles_won = battles_won;
        
        // Keep the event signature for compatibility
        uint256 skill = calculateSkill(tokenId);
        uint256 vice = calculateVice(tokenId);
        emit RapperStatsUpdated(tokenId, skill, vice, battles_won);
    }

    /**
     * @dev Increment wins for a rapper (called after winning a battle)
     * @param tokenId Token ID of the rapper
     */
    function incrementWins(uint256 tokenId) external onlyOwner {
        require(_exists(tokenId), "RapperNFT: token does not exist");
        
        rapperStats[tokenId].battles_won += 1;
        
        // Keep the event signature for compatibility
        uint256 skill = calculateSkill(tokenId);
        uint256 vice = calculateVice(tokenId);
        emit RapperStatsUpdated(
            tokenId,
            skill,
            vice,
            rapperStats[tokenId].battles_won
        );
    }
    
    /**
     * @dev Calculate the skill level of a rapper based on traits
     * @param tokenId Token ID of the rapper
     * @return uint256 Skill level
     */
    function calculateSkill(uint256 tokenId) public view returns (uint256) {
        require(_exists(tokenId), "RapperNFT: token does not exist");
        
        RapperStats storage stats = rapperStats[tokenId];
        
        // Start with a base skill level
        uint256 baseSkill = 65;
        
        // Negative traits reduce skill
        if (stats.weak_knees) baseSkill -= 5;
        if (stats.heavy_arms) baseSkill -= 5;
        if (stats.spaghetti_sweater) baseSkill -= 5;
        
        // Positive traits increase skill
        if (stats.calm_and_ready) baseSkill += 10;
        
        return baseSkill;
    }
    
    /**
     * @dev Calculate the vice level of a rapper based on traits
     * @param tokenId Token ID of the rapper
     * @return uint256 Vice level
     */
    function calculateVice(uint256 tokenId) public view returns (uint256) {
        require(_exists(tokenId), "RapperNFT: token does not exist");
        
        RapperStats storage stats = rapperStats[tokenId];
        
        // Count the number of negative traits
        uint256 viceCount = 0;
        if (stats.weak_knees) viceCount++;
        if (stats.heavy_arms) viceCount++;
        if (stats.spaghetti_sweater) viceCount++;
        
        // Each negative trait contributes to vice level
        return viceCount * 20; // Scale to 0-60 range
    }

    /**
     * @dev Update rapper traits based on days staked
     * @param tokenId Token ID of the rapper
     * @param daysStaked Number of days the rapper has been staked
     */
    function updateTraitsAfterStaking(uint256 tokenId, uint256 daysStaked) public onlyOwner {
        require(_exists(tokenId), "RapperNFT: token does not exist");
        
        RapperStats storage stats = rapperStats[tokenId];
        
        // Update traits based on days staked, following the original Move implementation
        if (daysStaked >= 1) stats.weak_knees = false;
        if (daysStaked >= 2) stats.heavy_arms = false;
        if (daysStaked >= 3) stats.spaghetti_sweater = false;
        if (daysStaked >= 4) stats.calm_and_ready = true;
        
        // Keep the event signature for compatibility
        uint256 skill = calculateSkill(tokenId);
        uint256 vice = calculateVice(tokenId);
        emit RapperStatsUpdated(
            tokenId,
            skill,
            vice,
            stats.battles_won
        );
    }
    
    /**
     * @dev Legacy function for compatibility with existing code
     * @param tokenId Token ID of the rapper
     * @param amount Amount to decrease vice by (used to calculate days staked)
     */
    function decreaseVice(uint256 tokenId, uint256 amount) external onlyOwner {
        // Convert amount to days staked (assuming 1 vice reduction = 1 day)
        uint256 daysStaked = amount;
        updateTraitsAfterStaking(tokenId, daysStaked);
    }

    /**
     * @dev Set the mint price
     * @param newPrice New mint price in ETH
     */
    function setMintPrice(uint256 newPrice) external onlyOwner {
        mintPrice = newPrice;
    }

    /**
     * @dev Set the base URI for token metadata
     * @param baseTokenURI New base URI
     */
    function setBaseURI(string memory baseTokenURI) external onlyOwner {
        _baseTokenURI = baseTokenURI;
    }

    /**
     * @dev Withdraw ETH from the contract
     */
    function withdraw() external onlyOwner {
        uint256 balance = address(this).balance;
        require(balance > 0, "RapperNFT: no balance to withdraw");
        
        (bool success, ) = payable(owner()).call{value: balance}("");
        require(success, "RapperNFT: withdrawal failed");
    }

    /**
     * @dev Check if a token exists
     * @param tokenId Token ID to check
     * @return bool True if the token exists
     */
    function _exists(uint256 tokenId) internal view returns (bool) {
        return tokenId > 0 && tokenId < _nextTokenId;
    }

    /**
     * @dev Generate a pseudo-random number
     * @param seed Seed for the random number
     * @param salt Additional salt for randomness
     * @return uint256 Pseudo-random number
     * @notice This function uses block.timestamp and block.prevrandao which are predictable sources
     * of randomness and could potentially be manipulated by miners. In a production environment,
     * consider using Chainlink VRF for secure randomness.
     */
    // aderyn-fp-next-line(weak-randomness)
    function _pseudoRandom(uint256 seed, string memory salt) internal view returns (uint256) {
        // Note: This is a simplified implementation for demonstration purposes.
        // In a production environment, consider using Chainlink VRF for secure randomness.
        return uint256(keccak256(abi.encodePacked(
            block.timestamp,
            block.prevrandao,
            msg.sender,
            seed,
            salt
        )));
    }

    /**
     * @dev Base URI for computing {tokenURI}
     * @return string Base URI
     */
    function _baseURI() internal view override returns (string memory) {
        return _baseTokenURI;
    }
}
