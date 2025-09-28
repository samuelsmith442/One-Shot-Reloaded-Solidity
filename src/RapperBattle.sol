// SPDX-License-Identifier: MIT
pragma solidity ^0.8.20;

import {Ownable} from "lib/openzeppelin-contracts/contracts/access/Ownable.sol";
import {ReentrancyGuard} from "lib/openzeppelin-contracts/contracts/utils/ReentrancyGuard.sol";
import {CRED} from "./CRED.sol";
import {RapperNFT} from "./RapperNFT.sol";

/**
 * @title RapperBattle
 * @dev Contract for creating and resolving battles between Rapper NFTs
 */
contract RapperBattle is Ownable, ReentrancyGuard {
    // Reference to the Rapper NFT contract
    RapperNFT public rapperNFT;
    
    // Reference to the CRED token contract
    CRED public credToken;
    
    // Battle struct
    struct Battle {
        address player1;         // Address of player 1
        address player2;         // Address of player 2
        uint256 tokenId1;        // Token ID of player 1's rapper
        uint256 tokenId2;        // Token ID of player 2's rapper
        uint256 wager;           // Amount of CRED tokens wagered by each player
        uint256 createdAt;       // Timestamp when the battle was created
        uint256 deadline;        // Deadline for joining the battle
        bool resolved;           // Whether the battle has been resolved
        address winner;          // Address of the winner (address(0) if not resolved)
    }
    
    // Array of all battles
    Battle[] public battles;
    
    // Mapping from battle ID to player's rapper token ID
    mapping(address => mapping(uint256 => uint256)) public playerRapperInBattle;
    
    // Protocol fee percentage (in basis points, e.g., 250 = 2.5%)
    uint256 public protocolFeeRate = 250;
    
    // Maximum basis points (100%)
    uint256 public constant MAX_BASIS_POINTS = 10000;
    
    // Battle timeout in seconds (default: 1 day)
    uint256 public battleTimeout = 86400;
    
    // Events
    event BattleCreated(
        uint256 indexed battleId,
        address indexed player1,
        uint256 tokenId1,
        uint256 wager,
        uint256 deadline
    );
    
    event BattleJoined(
        uint256 indexed battleId,
        address indexed player2,
        uint256 tokenId2
    );
    
    event BattleResolved(
        uint256 indexed battleId,
        address indexed winner,
        uint256 winnerTokenId,
        uint256 prize
    );
    
    event BattleCancelled(uint256 indexed battleId);
    
    /**
     * @dev Constructor
     * @param _rapperNFT Address of the RapperNFT contract
     * @param _credToken Address of the CRED token contract
     */
    constructor(address _rapperNFT, address _credToken) Ownable(msg.sender) {
        require(_rapperNFT != address(0), "RapperBattle: rapper NFT is zero address");
        require(_credToken != address(0), "RapperBattle: CRED token is zero address");
        
        rapperNFT = RapperNFT(_rapperNFT);
        credToken = CRED(_credToken);
    }
    
    /**
     * @dev Create a new battle
     * @param tokenId Token ID of the rapper to battle with
     * @param wager Amount of CRED tokens to wager
     * @return battleId ID of the created battle
     */
    // aderyn-fp-next-line(reentrancy-state-change)
    function createBattle(uint256 tokenId, uint256 wager) external nonReentrant returns (uint256) {
        // Checks
        require(rapperNFT.ownerOf(tokenId) == msg.sender, "RapperBattle: not the owner of the rapper");
        require(wager > 0, "RapperBattle: wager must be greater than 0");
        require(credToken.balanceOf(msg.sender) >= wager, "RapperBattle: insufficient CRED balance");
        
        // Effects (update state)
        uint256 deadline = block.timestamp + battleTimeout;
        uint256 battleId = battles.length;
        
        battles.push(Battle({
            player1: msg.sender,
            player2: address(0),
            tokenId1: tokenId,
            tokenId2: 0,
            wager: wager,
            createdAt: block.timestamp,
            deadline: deadline,
            resolved: false,
            winner: address(0)
        }));
        
        // Record player's rapper in this battle
        playerRapperInBattle[msg.sender][battleId] = tokenId;
        
        // Interactions (external calls)
        credToken.transferFrom(msg.sender, address(this), wager);
        
        emit BattleCreated(
            battleId,
            msg.sender,
            tokenId,
            wager,
            deadline
        );
        
        return battleId;
    }
    
    /**
     * @dev Join an existing battle
     * @param battleId ID of the battle to join
     * @param tokenId Token ID of the rapper to battle with
     */
    // aderyn-fp-next-line(reentrancy-state-change)
    function joinBattle(uint256 battleId, uint256 tokenId) external nonReentrant {
        // Checks
        require(battleId < battles.length, "RapperBattle: battle does not exist");
        
        Battle storage battle = battles[battleId];
        
        require(block.timestamp < battle.deadline, "RapperBattle: battle deadline passed");
        require(battle.player2 == address(0), "RapperBattle: battle already joined");
        require(battle.player1 != msg.sender, "RapperBattle: cannot join your own battle");
        require(rapperNFT.ownerOf(tokenId) == msg.sender, "RapperBattle: not the owner of the rapper");
        require(credToken.balanceOf(msg.sender) >= battle.wager, "RapperBattle: insufficient CRED balance");
        
        // Effects (update state)
        battle.player2 = msg.sender;
        battle.tokenId2 = tokenId;
        
        // Record player's rapper in this battle
        playerRapperInBattle[msg.sender][battleId] = tokenId;
        
        // Interactions (external calls)
        credToken.transferFrom(msg.sender, address(this), battle.wager);
        
        emit BattleJoined(battleId, msg.sender, tokenId);
        
        // Automatically resolve the battle
        _resolveBattle(battleId);
    }
    
    /**
     * @dev Cancel a battle that hasn't been joined yet
     * @param battleId ID of the battle to cancel
     */
    function cancelBattle(uint256 battleId) external nonReentrant {
        // Checks
        require(battleId < battles.length, "RapperBattle: battle does not exist");
        
        Battle storage battle = battles[battleId];
        
        require(battle.player1 == msg.sender, "RapperBattle: not the battle creator");
        require(battle.player2 == address(0), "RapperBattle: battle already joined");
        require(!battle.resolved, "RapperBattle: battle already resolved");
        
        // Store the wager amount for later use
        uint256 wagerAmount = battle.wager;
        
        // Effects (update state)
        battle.resolved = true;
        delete playerRapperInBattle[msg.sender][battleId];
        
        // Interactions (external calls)
        credToken.transfer(msg.sender, wagerAmount);
        
        emit BattleCancelled(battleId);
    }
    
    /**
     * @dev Resolve a battle that has timed out
     * @param battleId ID of the battle to resolve
     */
    function timeoutBattle(uint256 battleId) external nonReentrant {
        // Checks
        require(battleId < battles.length, "RapperBattle: battle does not exist");
        
        Battle storage battle = battles[battleId];
        
        require(!battle.resolved, "RapperBattle: battle already resolved");
        require(block.timestamp >= battle.deadline, "RapperBattle: deadline not reached");
        require(battle.player2 == address(0), "RapperBattle: battle already joined");
        
        // Store values for later use
        address player1 = battle.player1;
        uint256 wagerAmount = battle.wager;
        
        // Effects (update state)
        battle.resolved = true;
        delete playerRapperInBattle[player1][battleId];
        
        // Interactions (external calls)
        credToken.transfer(player1, wagerAmount);
        
        emit BattleCancelled(battleId);
    }
    
    /**
     * @dev Internal function to resolve a battle
     * @param battleId ID of the battle to resolve
     */
    function _resolveBattle(uint256 battleId) internal {
        Battle storage battle = battles[battleId];
        
        // Determine the winner
        (address winner, uint256 winnerTokenId) = _determineWinner(battleId, battle);
        
        // Store values for later use
        address player1 = battle.player1;
        address player2 = battle.player2;
        uint256 wagerAmount = battle.wager;
        
        // Calculate prize
        uint256 totalWager = wagerAmount * 2;
        uint256 protocolFee = (totalWager * protocolFeeRate) / MAX_BASIS_POINTS;
        uint256 prize = totalWager - protocolFee;
        
        // Get current stats before making external calls
        (bool wk, bool ha, bool ss, bool cr, uint256 battles_won) = rapperNFT.rapperStats(winnerTokenId);
        
        // Effects (update state)
        battle.resolved = true;
        battle.winner = winner;
        
        // Clear players' rappers in this battle
        delete playerRapperInBattle[player1][battleId];
        delete playerRapperInBattle[player2][battleId];
        
        // Interactions (external calls)
        credToken.transfer(winner, prize);
        
        // Update with incremented wins
        rapperNFT.updateRapperStats(winnerTokenId, wk, ha, ss, cr, battles_won + 1);
        
        emit BattleResolved(battleId, winner, winnerTokenId, prize);
    }
    
    /**
     * @dev Internal function to determine the winner of a battle
     * @param battleId ID of the battle
     * @param battle Battle struct
     * @return winner Address of the winner
     * @return winnerTokenId Token ID of the winner's rapper
     */
    function _determineWinner(uint256 battleId, Battle storage battle) internal view returns (address winner, uint256 winnerTokenId) {
        // Get rapper skill levels using the calculateSkill function
        uint256 skill1 = rapperNFT.calculateSkill(battle.tokenId1);
        uint256 skill2 = rapperNFT.calculateSkill(battle.tokenId2);
        
        // Get rapper vice levels using the calculateVice function
        uint256 vice1 = rapperNFT.calculateVice(battle.tokenId1);
        uint256 vice2 = rapperNFT.calculateVice(battle.tokenId2);
        
        // Get rapper battles won
        (,,,,uint256 wins1) = rapperNFT.rapperStats(battle.tokenId1);
        (,,,,uint256 wins2) = rapperNFT.rapperStats(battle.tokenId2);
        
        // Calculate battle scores
        // Higher skill is better, higher vice is worse
        uint256 score1 = _calculateBattleScore(skill1, vice1, wins1);
        uint256 score2 = _calculateBattleScore(skill2, vice2, wins2);
        
        // Add randomness factor
        uint256 randomFactor = _pseudoRandom(battleId);
        
        // Determine winner
        if ((score1 + (randomFactor % 20)) > (score2 + ((randomFactor / 20) % 20))) {
            winner = battle.player1;
            winnerTokenId = battle.tokenId1;
        } else {
            winner = battle.player2;
            winnerTokenId = battle.tokenId2;
        }
        
        return (winner, winnerTokenId);
    }
    
    /**
     * @dev Calculate battle score based on rapper stats
     * @param skill Skill level
     * @param vice Vice level
     * @param wins Number of wins
     * @return score Battle score
     */
    function _calculateBattleScore(
        uint256 skill,
        uint256 vice,
        uint256 wins
    ) internal pure returns (uint256) {
        // Higher skill is better, higher vice is worse
        // Wins provide a small bonus
        if (skill > vice) {
            return skill - vice + (wins / 10);
        } else {
            return 1 + (wins / 10); // Minimum score of 1
        }
    }
    
    /**
     * @dev Generate a pseudo-random number
     * @param seed Seed for the random number
     * @return uint256 Pseudo-random number
     * @notice This function uses block.timestamp and block.prevrandao which are predictable sources
     * of randomness and could potentially be manipulated by miners. In a production environment,
     * consider using Chainlink VRF for secure randomness.
     */
    // aderyn-fp-next-line(weak-randomness)
    function _pseudoRandom(uint256 seed) internal view returns (uint256) {
        // Note: This is a simplified implementation for demonstration purposes.
        // In a production environment, consider using Chainlink VRF for secure randomness.
        return uint256(keccak256(abi.encodePacked(
            block.timestamp,
            block.prevrandao,
            msg.sender,
            seed
        )));
    }
    
    /**
     * @dev Set the protocol fee rate
     * @param _protocolFeeRate New protocol fee rate (in basis points)
     */
    function setProtocolFeeRate(uint256 _protocolFeeRate) external onlyOwner {
        require(_protocolFeeRate <= MAX_BASIS_POINTS, "RapperBattle: fee rate exceeds maximum");
        protocolFeeRate = _protocolFeeRate;
    }
    
    /**
     * @dev Set the battle timeout
     * @param _battleTimeout New battle timeout in seconds
     */
    function setBattleTimeout(uint256 _battleTimeout) external onlyOwner {
        require(_battleTimeout > 0, "RapperBattle: timeout must be greater than 0");
        battleTimeout = _battleTimeout;
    }
    
    /**
     * @dev Get the total number of battles
     * @return uint256 Number of battles
     */
    function getBattleCount() external view returns (uint256) {
        return battles.length;
    }
    
    /**
     * @dev Withdraw protocol fees
     */
    function withdrawProtocolFees() external onlyOwner {
        uint256 balance = credToken.balanceOf(address(this));
        require(balance > 0, "RapperBattle: no balance to withdraw");
        
        credToken.transfer(owner(), balance);
    }
}
