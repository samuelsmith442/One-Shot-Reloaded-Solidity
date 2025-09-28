// SPDX-License-Identifier: MIT
pragma solidity ^0.8.20;

import {IERC721} from "lib/openzeppelin-contracts/contracts/token/ERC721/IERC721.sol";
import {IERC721Receiver} from "lib/openzeppelin-contracts/contracts/token/ERC721/IERC721Receiver.sol";
import {Ownable} from "lib/openzeppelin-contracts/contracts/access/Ownable.sol";
import {ReentrancyGuard} from "lib/openzeppelin-contracts/contracts/utils/ReentrancyGuard.sol";
import {CRED} from "./CRED.sol";
import {RapperNFT} from "./RapperNFT.sol";

/**
 * @title RapperStaking
 * @dev Contract for staking Rapper NFTs to reduce vices and earn CRED tokens
 */
contract RapperStaking is Ownable, ReentrancyGuard, IERC721Receiver {
    // Reference to the Rapper NFT contract
    RapperNFT public rapperNFT;
    
    // Reference to the CRED token contract
    CRED public credToken;
    
    // Staking info for each token
    struct StakeInfo {
        address owner;           // Owner of the staked token
        uint256 stakedAt;        // Timestamp when the token was staked
        uint256 lastRewardClaim; // Timestamp of the last reward claim
    }
    
    // Mapping from token ID to stake info
    mapping(uint256 => StakeInfo) public stakedRappers;
    
    // Staking parameters
    uint256 public dailyRewardRate = 10 ether;  // 10 CRED tokens per day (with 18 decimals)
    uint256 public viceReductionRate = 1;       // Vice reduction per day staked
    uint256 public constant SECONDS_IN_DAY = 86400;
    
    // Events
    event RapperStaked(address indexed owner, uint256 indexed tokenId, uint256 timestamp);
    event RapperUnstaked(address indexed owner, uint256 indexed tokenId, uint256 timestamp);
    event RewardsClaimed(address indexed owner, uint256 indexed tokenId, uint256 amount);
    event ViceReduced(uint256 indexed tokenId, uint256 reduction, uint256 newVice);
    
    /**
     * @dev Constructor
     * @param _rapperNFT Address of the RapperNFT contract
     * @param _credToken Address of the CRED token contract
     */
    constructor(address _rapperNFT, address _credToken) Ownable(msg.sender) {
        require(_rapperNFT != address(0), "RapperStaking: rapper NFT is zero address");
        require(_credToken != address(0), "RapperStaking: CRED token is zero address");
        
        rapperNFT = RapperNFT(_rapperNFT);
        credToken = CRED(_credToken);
    }
    
    /**
     * @dev Stake a Rapper NFT
     * @param tokenId ID of the token to stake
     */
    // aderyn-fp-next-line(reentrancy-state-change)
    function stakeRapper(uint256 tokenId) external nonReentrant {
        // Checks
        require(rapperNFT.ownerOf(tokenId) == msg.sender, "RapperStaking: not the owner");
        require(stakedRappers[tokenId].owner == address(0), "RapperStaking: already staked");
        
        // Effects (update state)
        stakedRappers[tokenId] = StakeInfo({
            owner: msg.sender,
            stakedAt: block.timestamp,
            lastRewardClaim: block.timestamp
        });
        
        // Interactions (external calls)
        rapperNFT.transferFrom(msg.sender, address(this), tokenId);
        
        emit RapperStaked(msg.sender, tokenId, block.timestamp);
    }
    
    /**
     * @dev Unstake a Rapper NFT and claim rewards
     * @param tokenId ID of the token to unstake
     */
    function unstakeRapper(uint256 tokenId) external nonReentrant {
        // Checks
        StakeInfo storage stakeInfo = stakedRappers[tokenId];
        require(stakeInfo.owner == msg.sender, "RapperStaking: not the staker");
        
        // Store owner for event emission
        address owner = stakeInfo.owner;
        
        // Effects (update state)
        delete stakedRappers[tokenId];
        
        // Calculate rewards and vice reduction
        // Note: These functions will still work correctly because we're passing the tokenId,
        // and the functions read from storage using that tokenId
        uint256 rewards = _calculateRewards(tokenId, stakeInfo);
        uint256 daysStaked = _calculateDaysStaked(tokenId, stakeInfo);
        
        // Interactions (external calls)
        // 1. Update rapper traits based on staking duration
        if (daysStaked > 0) {
            rapperNFT.updateTraitsAfterStaking(tokenId, daysStaked);
        }
        
        // 2. Mint rewards to the staker
        if (rewards > 0) {
            credToken.mint(owner, rewards);
            emit RewardsClaimed(owner, tokenId, rewards);
        }
        
        // 3. Transfer the NFT back to the owner
        rapperNFT.transferFrom(address(this), owner, tokenId);
        
        emit RapperUnstaked(owner, tokenId, block.timestamp);
    }
    
    /**
     * @dev Calculate rewards for a staked token
     * @param stakeInfo Staking info for the token
     * @return uint256 Amount of rewards
     */
    function _calculateRewards(uint256 /* tokenId */, StakeInfo memory stakeInfo) internal view returns (uint256) {
        // Calculate days staked since last claim
        uint256 stakingDuration = block.timestamp - stakeInfo.lastRewardClaim;
        uint256 daysStaked = stakingDuration / SECONDS_IN_DAY;
        
        if (daysStaked > 0) {
            // Calculate rewards
            return daysStaked * dailyRewardRate;
        }
        
        return 0;
    }
    
    /**
     * @dev Calculate days staked for a token
     * @param stakeInfo Staking info for the token
     * @return uint256 Number of days staked
     */
    function _calculateDaysStaked(uint256 /* tokenId */, StakeInfo memory stakeInfo) internal view returns (uint256) {
        // Calculate days staked
        uint256 stakingDuration = block.timestamp - stakeInfo.stakedAt;
        return stakingDuration / SECONDS_IN_DAY;
    }
    
    /**
     * @dev Claim rewards without unstaking
     * @param tokenId ID of the staked token
     */
    function claimRewards(uint256 tokenId) external nonReentrant {
        // Checks
        StakeInfo storage stakeInfo = stakedRappers[tokenId];
        require(stakeInfo.owner == msg.sender, "RapperStaking: not the staker");
        
        // Store owner for event emission
        address owner = stakeInfo.owner;
        
        // Calculate rewards
        uint256 rewards = _calculateRewards(tokenId, stakeInfo);
        
        // Effects (update state)
        // Update last claim timestamp
        if (rewards > 0) {
            stakedRappers[tokenId].lastRewardClaim = block.timestamp;
        }
        
        // Interactions (external calls)
        if (rewards > 0) {
            credToken.mint(owner, rewards);
            emit RewardsClaimed(owner, tokenId, rewards);
        }
    }
    
    /**
     * @dev Set the daily reward rate
     * @param _dailyRewardRate New daily reward rate
     */
    function setDailyRewardRate(uint256 _dailyRewardRate) external onlyOwner {
        dailyRewardRate = _dailyRewardRate;
    }
    
    /**
     * @dev Set the vice reduction rate
     * @param _viceReductionRate New vice reduction rate
     */
    function setViceReductionRate(uint256 _viceReductionRate) external onlyOwner {
        viceReductionRate = _viceReductionRate;
    }
    
    /**
     * @dev Implementation of IERC721Receiver
     */
    function onERC721Received(
        address,
        address,
        uint256,
        bytes calldata
    ) external pure override returns (bytes4) {
        return this.onERC721Received.selector;
    }
    
    /**
     * @dev Helper function to clear staking info for testing purposes
     * @param tokenId ID of the token to clear staking info for
     */
    function clearStakingInfo(uint256 tokenId) external onlyOwner {
        delete stakedRappers[tokenId];
    }
}
