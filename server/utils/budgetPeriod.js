function currentPeriodRange(period, now = new Date()) {
  if (period === "daily") {
    return {
      startDate: new Date(now.getFullYear(), now.getMonth(), now.getDate(), 0, 0, 0, 0),
      endDate: new Date(now.getFullYear(), now.getMonth(), now.getDate(), 23, 59, 59, 999),
    };
  }
  if (period === "weekly") {
    const day = now.getDay();
    const monday = new Date(
      now.getFullYear(),
      now.getMonth(),
      now.getDate() - day + (day === 0 ? -6 : 1),
      0,
      0,
      0,
      0,
    );
    return {
      startDate: monday,
      endDate: new Date(monday.getTime() + 7 * 24 * 60 * 60 * 1000 - 1),
    };
  }
  if (period === "monthly") {
    return {
      startDate: new Date(now.getFullYear(), now.getMonth(), 1, 0, 0, 0, 0),
      endDate: new Date(now.getFullYear(), now.getMonth() + 1, 0, 23, 59, 59, 999),
    };
  }
  return null;
}

/**
 * Resolves the active date range for a budget.
 * Recurring budgets (daily, weekly, monthly) automatically roll forward
 * to the current period so spending resets at the start of every new period
 * without mutating historical records. Custom budgets keep their explicit range.
 */
function resolveBudgetPeriodRange(budget, now = new Date()) {
  if (!budget) return null;
  const period = budget.period || "monthly";
  if (period !== "custom") {
    const range = currentPeriodRange(period, now);
    if (range) return range;
  }
  return {
    startDate: new Date(budget.startDate),
    endDate: new Date(budget.endDate),
  };
}

module.exports = {
  currentPeriodRange,
  resolveBudgetPeriodRange,
};
