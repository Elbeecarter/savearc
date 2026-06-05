// SPDX-License-Identifier: MIT
pragma solidity ^0.8.20;

import "@openzeppelin/contracts/token/ERC20/IERC20.sol";
import "@openzeppelin/contracts/utils/ReentrancyGuard.sol";

/**
 * @title CommunityPool
 * @notice Digital Ajo - Rotating savings groups on Arc Network
 */
contract CommunityPool is ReentrancyGuard {

    IERC20 public usdc;
    address public treasury;
    uint256 public platformFeeBps = 30; // 0.3%
    uint256 public constant BPS_DENOMINATOR = 10000;
    uint256 public constant MIN_MEMBERS = 3;
    uint256 public constant MAX_MEMBERS = 50;

    uint256 public poolCount;

    enum PoolStatus { Open, Active, Completed }

    struct Pool {
        string name;
        address creator;
        uint256 contributionAmount;
        uint256 cycleDuration;
        uint256 maxMembers;
        uint256 currentCycle;
        uint256 startTime;
        uint256 nextCycleTime;
        PoolStatus status;
        address[] members;
        address currentRecipient;
        uint256 poolBalance;
    }

    mapping(uint256 => Pool) public pools;
    mapping(uint256 => mapping(address => bool)) public isMember;
    mapping(uint256 => mapping(address => bool)) public hasPaidThisCycle;
    mapping(uint256 => mapping(address => bool)) public hasReceivedPayout;

    event PoolCreated(uint256 indexed poolId, address indexed creator, string name, uint256 contributionAmount);
    event MemberJoined(uint256 indexed poolId, address indexed member);
    event PoolStarted(uint256 indexed poolId);
    event ContributionMade(uint256 indexed poolId, uint256 cycle, address indexed member);
    event PayoutSent(uint256 indexed poolId, uint256 cycle, address indexed recipient, uint256 amount);
    event PoolCompleted(uint256 indexed poolId);

    constructor(address _usdc, address _treasury) {
        usdc = IERC20(_usdc);
        treasury = _treasury;
    }

    function createPool(
        string memory _name,
        uint256 _contributionAmount,
        uint256 _cycleDuration,
        uint256 _maxMembers
    ) external returns (uint256 poolId) {
        require(_contributionAmount >= 1e6, "Min contribution is 1 USDC");
        require(_cycleDuration >= 1 days, "Min cycle is 1 day");
        require(_maxMembers >= MIN_MEMBERS && _maxMembers <= MAX_MEMBERS, "Invalid member count");

        poolId = poolCount++;

        Pool storage pool = pools[poolId];
        pool.name = _name;
        pool.creator = msg.sender;
        pool.contributionAmount = _contributionAmount;
        pool.cycleDuration = _cycleDuration;
        pool.maxMembers = _maxMembers;
        pool.status = PoolStatus.Open;
        pool.members.push(msg.sender);

        isMember[poolId][msg.sender] = true;

        emit PoolCreated(poolId, msg.sender, _name, _contributionAmount);
        emit MemberJoined(poolId, msg.sender);
    }

    function joinPool(uint256 _poolId) external {
        Pool storage pool = pools[_poolId];
        require(pool.status == PoolStatus.Open, "Pool not open");
        require(pool.members.length < pool.maxMembers, "Pool is full");
        require(!isMember[_poolId][msg.sender], "Already a member");

        pool.members.push(msg.sender);
        isMember[_poolId][msg.sender] = true;

        emit MemberJoined(_poolId, msg.sender);

        if (pool.members.length == pool.maxMembers) {
            _startPool(_poolId);
        }
    }

    function startPool(uint256 _poolId) external {
        Pool storage pool = pools[_poolId];
        require(msg.sender == pool.creator, "Only creator");
        require(pool.status == PoolStatus.Open, "Pool not open");
        require(pool.members.length >= MIN_MEMBERS, "Not enough members");
        _startPool(_poolId);
    }

    function _startPool(uint256 _poolId) internal {
        Pool storage pool = pools[_poolId];
        pool.status = PoolStatus.Active;
        pool.startTime = block.timestamp;
        pool.nextCycleTime = block.timestamp + pool.cycleDuration;
        pool.currentRecipient = pool.members[0];
        emit PoolStarted(_poolId);
    }

    function contribute(uint256 _poolId) external nonReentrant {
        Pool storage pool = pools[_poolId];
        require(pool.status == PoolStatus.Active, "Pool not active");
        require(isMember[_poolId][msg.sender], "Not a member");
        require(!hasPaidThisCycle[_poolId][msg.sender], "Already paid this cycle");

        uint256 amount = pool.contributionAmount;
        uint256 fee = (amount * platformFeeBps) / BPS_DENOMINATOR;
        uint256 netAmount = amount - fee;

        require(usdc.transferFrom(msg.sender, address(this), netAmount), "Transfer failed");
        if (fee > 0) {
            require(usdc.transferFrom(msg.sender, treasury, fee), "Fee transfer failed");
        }

        hasPaidThisCycle[_poolId][msg.sender] = true;
        pool.poolBalance += netAmount;

        emit ContributionMade(_poolId, pool.currentCycle, msg.sender);

        if (_allMembersPaid(_poolId)) {
            _processPayout(_poolId);
        }
    }

    function _allMembersPaid(uint256 _poolId) internal view returns (bool) {
        Pool storage pool = pools[_poolId];
        for (uint256 i = 0; i < pool.members.length; i++) {
            if (!hasPaidThisCycle[_poolId][pool.members[i]]) return false;
        }
        return true;
    }

    function _processPayout(uint256 _poolId) internal {
        Pool storage pool = pools[_poolId];

        uint256 payout = pool.poolBalance;
        address recipient = pool.currentRecipient;

        pool.poolBalance = 0;
        hasReceivedPayout[_poolId][recipient] = true;

        require(usdc.transfer(recipient, payout), "Payout failed");
        emit PayoutSent(_poolId, pool.currentCycle, recipient, payout);

        // Reset for next cycle
        for (uint256 i = 0; i < pool.members.length; i++) {
            hasPaidThisCycle[_poolId][pool.members[i]] = false;
        }

        pool.currentCycle++;
        pool.nextCycleTime = block.timestamp + pool.cycleDuration;

        // Select next recipient
        if (pool.currentCycle >= pool.members.length) {
            pool.status = PoolStatus.Completed;
            emit PoolCompleted(_poolId);
        } else {
            pool.currentRecipient = pool.members[pool.currentCycle];
        }
    }

    function getPool(uint256 _poolId) external view returns (Pool memory) {
        return pools[_poolId];
    }

    function getPoolMembers(uint256 _poolId) external view returns (address[] memory) {
        return pools[_poolId].members;
    }

    function getMemberStatus(uint256 _poolId, address _member) external view returns (
        bool member,
        bool paidThisCycle,
        bool receivedPayout
    ) {
        return (
            isMember[_poolId][_member],
            hasPaidThisCycle[_poolId][_member],
            hasReceivedPayout[_poolId][_member]
        );
    }
}
