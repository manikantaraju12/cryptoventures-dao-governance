// SPDX-License-Identifier: MIT
pragma solidity 0.8.23;

/// @title Treasury
/// @notice Manages DAO treasury with multiple fund categories
contract Treasury {
    enum FundCategory {
        HighConviction,
        Experimental,
        Operational
    }

    mapping(FundCategory => uint256) public balances;
    mapping(FundCategory => uint256) public maxLimits;

    uint256 public totalBalance;

    event Deposit(address indexed member, uint256 amount);
    event Withdrawal(address indexed recipient, uint256 amount, FundCategory indexed category);
    event FundTransfer(FundCategory indexed from, FundCategory indexed to, uint256 amount);
    event MaxLimitSet(FundCategory indexed category, uint256 limit);

    constructor(
        uint256 highConvictionLimit,
        uint256 experimentalLimit,
        uint256 operationalLimit
    ) {
        maxLimits[FundCategory.HighConviction] = highConvictionLimit;
        maxLimits[FundCategory.Experimental] = experimentalLimit;
        maxLimits[FundCategory.Operational] = operationalLimit;
    }

    /// @notice Get balance of a fund category
    /// @param category The fund category
    /// @return The balance of the category
    function getBalance(FundCategory category) external view returns (uint256) {
        return balances[category];
    }

    /// @notice Get total treasury balance
    /// @return The total balance across all categories
    function getTotalBalance() external view returns (uint256) {
        return totalBalance;
    }

    /// @notice Get maximum limit for a category
    /// @param category The fund category
    /// @return The maximum limit
    function getMaxLimit(FundCategory category) external view returns (uint256) {
        return maxLimits[category];
    }

    /// @notice Internal function to withdraw funds
    /// @param recipient The recipient address
    /// @param amount The amount to withdraw
    /// @param category The fund category
    /// @return Whether the withdrawal was successful
    function _withdraw(
        address recipient,
        uint256 amount,
        FundCategory category
    ) internal returns (bool) {
        require(recipient != address(0), "Treasury: invalid recipient");
        require(amount > 0, "Treasury: invalid amount");
        require(balances[category] >= amount, "Treasury: insufficient balance");

        balances[category] -= amount;
        totalBalance -= amount;

        (bool success, ) = payable(recipient).call{value: amount}("");
        require(success, "Treasury: transfer failed");

        emit Withdrawal(recipient, amount, category);
        return true;
    }

    /// @notice Internal function to add funds
    /// @param category The fund category
    /// @param amount The amount to add
    /// @return Whether the deposit was successful
    function _deposit(FundCategory category, uint256 amount) internal returns (bool) {
        require(amount > 0, "Treasury: invalid amount");
        require(balances[category] + amount <= maxLimits[category], "Treasury: exceeds category limit");

        balances[category] += amount;
        totalBalance += amount;

        return true;
    }

    /// @notice Set maximum limit for a category
    /// @param category The fund category
    /// @param newLimit The new maximum limit
    function _setMaxLimit(FundCategory category, uint256 newLimit) internal {
        maxLimits[category] = newLimit;
        emit MaxLimitSet(category, newLimit);
    }

    /// @notice Transfer funds between categories
    /// @param from Source category
    /// @param to Destination category
    /// @param amount Amount to transfer
    function _transferBetweenCategories(
        FundCategory from,
        FundCategory to,
        uint256 amount
    ) internal {
        require(balances[from] >= amount, "Treasury: insufficient balance in source");
        require(balances[to] + amount <= maxLimits[to], "Treasury: exceeds destination limit");

        balances[from] -= amount;
        balances[to] += amount;

        emit FundTransfer(from, to, amount);
    }
}
