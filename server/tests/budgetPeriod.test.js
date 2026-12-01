const { describe, it } = require("node:test");
const assert = require("node:assert/strict");
const { currentPeriodRange, resolveBudgetPeriodRange } = require("../utils/budgetPeriod");

describe("Budget period resolution and monthly reset", () => {
  it("rolls monthly budgets forward to the current month without modifying stored dates", () => {
    const novBudget = {
      period: "monthly",
      startDate: new Date(2026, 10, 1, 0, 0, 0, 0),
      endDate: new Date(2026, 10, 30, 23, 59, 59, 999),
    };

    const decFirst = new Date(2026, 11, 1, 19, 30, 0, 0);
    const resolved = resolveBudgetPeriodRange(novBudget, decFirst);

    assert.equal(resolved.startDate.getFullYear(), 2026);
    assert.equal(resolved.startDate.getMonth(), 11);
    assert.equal(resolved.startDate.getDate(), 1);
    assert.equal(resolved.startDate.getHours(), 0);
    assert.equal(resolved.startDate.getMinutes(), 0);

    assert.equal(resolved.endDate.getFullYear(), 2026);
    assert.equal(resolved.endDate.getMonth(), 11);
    assert.equal(resolved.endDate.getDate(), 31);
    assert.equal(resolved.endDate.getHours(), 23);
    assert.equal(resolved.endDate.getMinutes(), 59);
  });

  it("rolls weekly budgets to the current Monday-Sunday window", () => {
    const oldWeeklyBudget = {
      period: "weekly",
      startDate: new Date(2026, 10, 2, 0, 0, 0, 0),
      endDate: new Date(2026, 10, 8, 23, 59, 59, 999),
    };

    // Tuesday Dec 1, 2026 -> Monday is Nov 30, 2026, Sunday is Dec 6, 2026
    const tuesday = new Date(2026, 11, 1, 12, 0, 0, 0);
    const resolved = resolveBudgetPeriodRange(oldWeeklyBudget, tuesday);

    assert.equal(resolved.startDate.getFullYear(), 2026);
    assert.equal(resolved.startDate.getMonth(), 10);
    assert.equal(resolved.startDate.getDate(), 30);

    assert.equal(resolved.endDate.getFullYear(), 2026);
    assert.equal(resolved.endDate.getMonth(), 11);
    assert.equal(resolved.endDate.getDate(), 6);
  });

  it("rolls daily budgets to the current day", () => {
    const oldDailyBudget = {
      period: "daily",
      startDate: new Date(2026, 10, 30, 0, 0, 0, 0),
      endDate: new Date(2026, 10, 30, 23, 59, 59, 999),
    };

    const decFirst = new Date(2026, 11, 1, 8, 15, 0, 0);
    const resolved = resolveBudgetPeriodRange(oldDailyBudget, decFirst);

    assert.equal(resolved.startDate.getFullYear(), 2026);
    assert.equal(resolved.startDate.getMonth(), 11);
    assert.equal(resolved.startDate.getDate(), 1);
    assert.equal(resolved.endDate.getDate(), 1);
  });

  it("preserves explicit startDate and endDate for custom budgets", () => {
    const customStart = new Date(2026, 10, 10, 0, 0, 0, 0);
    const customEnd = new Date(2026, 11, 15, 23, 59, 59, 999);
    const customBudget = {
      period: "custom",
      startDate: customStart,
      endDate: customEnd,
    };

    const resolved = resolveBudgetPeriodRange(customBudget, new Date(2026, 11, 1));
    assert.equal(resolved.startDate.getTime(), customStart.getTime());
    assert.equal(resolved.endDate.getTime(), customEnd.getTime());
    assert.equal(currentPeriodRange("custom"), null);
  });
});
