// SPDX-License-Identifier: MIT
pragma solidity ^0.8.20;

import "@openzeppelin/contracts/token/ERC20/IERC20.sol";
import "@openzeppelin/contracts/utils/ReentrancyGuard.sol";

/**
 * @title PersonalVault
 * @notice Personal savings vaults for SaveArc - Built on Arc Network
 */
contract PersonalVault is ReentrancyGuard {

    IERC20 public usdc;
    address public treasury;
    uint256 public platformFeeBps = 50; // 0.5%
    uint256 public constant BPS_DENOMINATOR = 10000;
    uint256 public constant EMERGENCY_PENALTY_BPS = 1000; // 10%
    uint256 public constant MAX_FEE_CAP = 5 * 1e6; // 5 USDC

    struct SavingsGoal {
        string name;
        uint256 targetAmount;
        uint256 currentAmount;
        uint256 deadline;
        uint256 lockPeriod;
        uint256 createdAt;
        uint256 lastDepositTime;
        bool isActive;
    }

    mapping(address => SavingsGoal[]) public userGoals;

    event GoalCreated(address indexed user, uint256 indexed goalId, string name, uint256 targetAmount);
    event Deposited(address indexed user, uint256 indexed goalId, uint256 amount, uint256 newBalance);
    event Withdrawn(address indexed user, uint256 indexed goalId, uint256 amount, bool isEmergency);
    event GoalCompleted(address indexed user, uint256 indexed goalId, uint256 finalAmount);

    constructor(address _usdc, address _treasury) {
        usdc = IERC20(_usdc);
        treasury = _treasury;
    }

    function createGoal(
        string memory _name,
        uint256 _targetAmount,
        uint256 _deadline,
        uint256 _lockPeriod
    ) external returns (uint256 goalId) {
        require(_targetAmount > 0, "Target must be > 0");
        require(_deadline > block.timestamp, "Deadline must be in future");
        require(_lockPeriod > 0, "Lock period must be > 0");

        userGoals[msg.sender].push(SavingsGoal({
            name: _name,
            targetAmount: _targetAmount,
            currentAmount: 0,
            deadline: _deadline,
            lockPeriod: _lockPeriod,
            createdAt: block.timestamp,
            lastDepositTime: 0,
            isActive: true
        }));

        goalId = userGoals[msg.sender].length - 1;
        emit GoalCreated(msg.sender, goalId, _name, _targetAmount);
    }

    function deposit(uint256 _goalId, uint256 _amount) external nonReentrant {
        require(_amount > 0, "Amount must be > 0");
        require(_goalId < userGoals[msg.sender].length, "Goal not found");
        require(userGoals[msg.sender][_goalId].isActive, "Goal not active");

        uint256 fee = (_amount * platformFeeBps) / BPS_DENOMINATOR;
        if (fee > MAX_FEE_CAP) fee = MAX_FEE_CAP;
        uint256 netAmount = _amount - fee;

        require(usdc.transferFrom(msg.sender, address(this), netAmount), "Transfer failed");
        if (fee > 0) {
            require(usdc.transferFrom(msg.sender, treasury, fee), "Fee transfer failed");
        }

        SavingsGoal storage goal = userGoals[msg.sender][_goalId];
        goal.currentAmount += netAmount;
        goal.lastDepositTime = block.timestamp;

        emit Deposited(msg.sender, _goalId, netAmount, goal.currentAmount);

        if (goal.currentAmount >= goal.targetAmount) {
            emit GoalCompleted(msg.sender, _goalId, goal.currentAmount);
        }
    }

    function withdraw(uint256 _goalId) external nonReentrant {
        require(_goalId < userGoals[msg.sender].length, "Goal not found");
        SavingsGoal storage goal = userGoals[msg.sender][_goalId];
        require(goal.isActive, "Goal not active");
        require(goal.currentAmount > 0, "Nothing to withdraw");
        require(
            block.timestamp >= goal.lastDepositTime + goal.lockPeriod,
            "Still locked"
        );

        uint256 amount = goal.currentAmount;
        goal.currentAmount = 0;
        goal.isActive = false;

        require(usdc.transfer(msg.sender, amount), "Transfer failed");
        emit Withdrawn(msg.sender, _goalId, amount, false);
    }

    function emergencyWithdraw(uint256 _goalId, uint256 _amount) external nonReentrant {
        require(_goalId < userGoals[msg.sender].length, "Goal not found");
        SavingsGoal storage goal = userGoals[msg.sender][_goalId];
        require(goal.isActive, "Goal not active");
        require(_amount > 0 && _amount <= goal.currentAmount, "Invalid amount");

        uint256 penalty = (_amount * EMERGENCY_PENALTY_BPS) / BPS_DENOMINATOR;
        uint256 netAmount = _amount - penalty;

        goal.currentAmount -= _amount;

        require(usdc.transfer(msg.sender, netAmount), "Transfer failed");
        require(usdc.transfer(treasury, penalty), "Penalty transfer failed");

        emit Withdrawn(msg.sender, _goalId, netAmount, true);
    }

    function getUserGoals(address _user) external view returns (SavingsGoal[] memory) {
        return userGoals[_user];
    }

    function getGoal(address _user, uint256 _goalId) external view returns (SavingsGoal memory) {
        return userGoals[_user][_goalId];
    }

    function timeUntilUnlock(address _user, uint256 _goalId) external view returns (uint256) {
        SavingsGoal memory goal = userGoals[_user][_goalId];
        uint256 unlockTime = goal.lastDepositTime + goal.lockPeriod;
        if (block.timestamp >= unlockTime) return 0;
        return unlockTime - block.timestamp;
    }
}
