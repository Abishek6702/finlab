/// Typed data models and currency helpers matching the FinLab Express API.
library;

String formatMoney(num amount, String currency) {
  final code = currency.toUpperCase();
  final symbol = switch (code) {
    'INR' => '₹',
    'USD' => r'$',
    'EUR' => '€',
    'GBP' => '£',
    'JPY' => '¥',
    _ => '$code ',
  };
  final negative = amount < 0;
  final absVal = amount.abs().toStringAsFixed(code == 'JPY' ? 0 : 2);
  final parts = absVal.split('.');
  final whole = parts[0];
  final buffer = StringBuffer();
  for (var i = 0; i < whole.length; i++) {
    final posFromRight = whole.length - i;
    if (i > 0 && posFromRight % 3 == 0) {
      buffer.write(',');
    }
    buffer.write(whole[i]);
  }
  final formatted = parts.length > 1 ? '$buffer.${parts[1]}' : '$buffer';
  return negative ? '-$symbol$formatted' : '$symbol$formatted';
}

String formatShortDate(DateTime? dt) {
  if (dt == null) return '';
  final local = dt.toLocal();
  const months = [
    'Jan',
    'Feb',
    'Mar',
    'Apr',
    'May',
    'Jun',
    'Jul',
    'Aug',
    'Sep',
    'Oct',
    'Nov',
    'Dec',
  ];
  return '${local.day.toString().padLeft(2, '0')} ${months[local.month - 1]} ${local.year}';
}

double _toDouble(dynamic value, [double fallback = 0]) {
  if (value is num) return value.toDouble();
  if (value is String) return double.tryParse(value) ?? fallback;
  return fallback;
}

int _toInt(dynamic value, [int fallback = 0]) {
  if (value is int) return value;
  if (value is num) return value.round();
  if (value is String) return int.tryParse(value) ?? fallback;
  return fallback;
}

DateTime? _toDate(dynamic value) {
  if (value is String && value.isNotEmpty) return DateTime.tryParse(value);
  return null;
}

class FinLabUser {
  const FinLabUser({
    required this.id,
    required this.firstName,
    required this.lastName,
    required this.email,
    this.phone = '',
    this.profileImage = '',
    this.baseCurrency = 'INR',
    this.country = 'IN',
    this.timezone = 'IST',
    this.language = 'en',
    this.weekStartsOn = 'Monday',
    this.onboardingCompleted = false,
  });

  final String id;
  final String firstName;
  final String lastName;
  final String email;
  final String phone;
  final String profileImage;
  final String baseCurrency;
  final String country;
  final String timezone;
  final String language;
  final String weekStartsOn;
  final bool onboardingCompleted;

  String get fullName {
    final name = '$firstName $lastName'.trim();
    return name.isEmpty ? email : name;
  }

  String get initials {
    final f = firstName.isNotEmpty ? firstName[0].toUpperCase() : '';
    final l = lastName.isNotEmpty ? lastName[0].toUpperCase() : '';
    final combined = '$f$l';
    if (combined.isNotEmpty) return combined;
    return email.isNotEmpty ? email[0].toUpperCase() : 'FL';
  }

  factory FinLabUser.fromJson(Map<String, dynamic> json) {
    return FinLabUser(
      id: (json['_id'] ?? json['id'] ?? '').toString(),
      firstName: (json['firstName'] ?? '').toString(),
      lastName: (json['lastName'] ?? '').toString(),
      email: (json['email'] ?? '').toString(),
      phone: (json['phone'] ?? '').toString(),
      profileImage: (json['profileImage'] ?? '').toString(),
      baseCurrency: (json['baseCurrency'] ?? 'INR').toString(),
      country: (json['country'] ?? 'IN').toString(),
      timezone: (json['timezone'] ?? 'IST').toString(),
      language: (json['language'] ?? 'en').toString(),
      weekStartsOn: (json['weekStartsOn'] ?? 'Monday').toString(),
      onboardingCompleted: json['onboardingCompleted'] == true,
    );
  }

  Map<String, dynamic> toJson() => {
        '_id': id,
        'firstName': firstName,
        'lastName': lastName,
        'email': email,
        'phone': phone,
        'profileImage': profileImage,
        'baseCurrency': baseCurrency,
        'country': country,
        'timezone': timezone,
        'language': language,
        'weekStartsOn': weekStartsOn,
        'onboardingCompleted': onboardingCompleted,
      };
}

class AccountModel {
  const AccountModel({
    required this.id,
    required this.name,
    required this.type,
    required this.currency,
    required this.currentBalance,
    this.openingBalance = 0,
    this.description = '',
    this.isDefault = false,
    this.isArchived = false,
    this.hasTransactions = false,
  });

  final String id;
  final String name;
  final String type;
  final String currency;
  final double currentBalance;
  final double openingBalance;
  final String description;
  final bool isDefault;
  final bool isArchived;
  final bool hasTransactions;

  factory AccountModel.fromJson(Map<String, dynamic> json) {
    return AccountModel(
      id: (json['_id'] ?? json['id'] ?? '').toString(),
      name: (json['name'] ?? '').toString(),
      type: (json['type'] ?? 'bank').toString(),
      currency: (json['currency'] ?? 'INR').toString(),
      currentBalance: _toDouble(json['currentBalance']),
      openingBalance: _toDouble(json['openingBalance']),
      description: (json['description'] ?? '').toString(),
      isDefault: json['isDefault'] == true,
      isArchived: json['isArchived'] == true,
      hasTransactions: json['hasTransactions'] == true,
    );
  }
}

class CategoryModel {
  const CategoryModel({
    required this.id,
    required this.name,
    required this.type,
    this.icon = 'tag',
    this.color = '#1E5658',
    this.isSystem = false,
    this.usageCount = 0,
  });

  final String id;
  final String name;
  final String type;
  final String icon;
  final String color;
  final bool isSystem;
  final int usageCount;

  factory CategoryModel.fromJson(Map<String, dynamic> json) {
    return CategoryModel(
      id: (json['_id'] ?? json['id'] ?? '').toString(),
      name: (json['name'] ?? '').toString(),
      type: (json['type'] ?? 'expense').toString(),
      icon: (json['icon'] ?? 'tag').toString(),
      color: (json['color'] ?? '#1E5658').toString(),
      isSystem: json['isSystem'] == true,
      usageCount: _toInt(json['usageCount']),
    );
  }
}

class TransactionModel {
  const TransactionModel({
    required this.id,
    required this.type,
    required this.amount,
    required this.currency,
    required this.description,
    this.accountName = '',
    this.accountId = '',
    this.destinationAccountId = '',
    this.destinationAccountName = '',
    this.destinationAmount,
    this.categoryName = '',
    this.categoryId = '',
    this.originalTransactionId = '',
    this.transactionDate,
    this.notes = '',
    this.tags = const [],
    this.paymentMethod = 'other',
    this.isDeleted = false,
  });

  final String id;
  final String type;
  final double amount;
  final String currency;
  final String description;
  final String accountName;
  final String accountId;
  final String destinationAccountId;
  final String destinationAccountName;
  final double? destinationAmount;
  final String categoryName;
  final String categoryId;
  final String originalTransactionId;
  final DateTime? transactionDate;
  final String notes;
  final List<String> tags;
  final String paymentMethod;
  final bool isDeleted;

  factory TransactionModel.fromJson(Map<String, dynamic> json) {
    final acc = json['accountId'];
    final dest = json['destinationAccountId'];
    final cat = json['categoryId'];
    final rawTags = (json['tags'] as List?) ?? const [];
    return TransactionModel(
      id: (json['_id'] ?? json['id'] ?? '').toString(),
      type: (json['type'] ?? 'expense').toString(),
      amount: _toDouble(json['amount']),
      currency: (json['currency'] ?? 'INR').toString(),
      description: (json['description'] ?? '').toString(),
      accountName: acc is Map ? (acc['name'] ?? '').toString() : '',
      accountId: acc is Map ? (acc['_id'] ?? '').toString() : (acc ?? '').toString(),
      destinationAccountId:
          dest is Map ? (dest['_id'] ?? '').toString() : (dest ?? '').toString(),
      destinationAccountName: dest is Map ? (dest['name'] ?? '').toString() : '',
      destinationAmount: json['destinationAmount'] != null
          ? _toDouble(json['destinationAmount'])
          : null,
      categoryName: cat is Map ? (cat['name'] ?? '').toString() : '',
      categoryId: cat is Map ? (cat['_id'] ?? '').toString() : (cat ?? '').toString(),
      originalTransactionId: (json['originalTransactionId'] ?? '').toString(),
      transactionDate: _toDate(json['transactionDate'] ?? json['createdAt']),
      notes: (json['notes'] ?? '').toString(),
      tags: rawTags.map((e) => e.toString()).where((e) => e.isNotEmpty).toList(),
      paymentMethod: (json['paymentMethod'] ?? 'other').toString(),
      isDeleted: json['isDeleted'] == true,
    );
  }
}

class BudgetModel {
  const BudgetModel({
    required this.id,
    required this.name,
    required this.type,
    required this.amount,
    required this.spent,
    required this.remaining,
    required this.percentUsed,
    required this.currency,
    required this.period,
    this.categoryId = '',
    this.categoryName = '',
    this.isOverspent = false,
    this.rolloverEnabled = false,
    this.isActive = true,
    this.startDate,
    this.endDate,
  });

  final String id;
  final String name;
  final String type;
  final double amount;
  final double spent;
  final double remaining;
  final int percentUsed;
  final String currency;
  final String period;
  final String categoryId;
  final String categoryName;
  final bool isOverspent;
  final bool rolloverEnabled;
  final bool isActive;
  final DateTime? startDate;
  final DateTime? endDate;

  factory BudgetModel.fromJson(Map<String, dynamic> json) {
    final cat = json['categoryId'];
    return BudgetModel(
      id: (json['_id'] ?? json['id'] ?? '').toString(),
      name: (json['name'] ?? '').toString(),
      type: (json['type'] ?? 'category').toString(),
      amount: _toDouble(json['amount']),
      spent: _toDouble(json['spent'] ?? json['currentSpent']),
      remaining: _toDouble(json['remaining']),
      percentUsed: _toInt(json['percentUsed']),
      currency: (json['currency'] ?? 'INR').toString(),
      period: (json['period'] ?? 'monthly').toString(),
      categoryId: cat is Map ? (cat['_id'] ?? '').toString() : (cat ?? '').toString(),
      categoryName: cat is Map ? (cat['name'] ?? '').toString() : '',
      isOverspent: json['isOverspent'] == true || json['isOverBudget'] == true,
      rolloverEnabled: json['rolloverEnabled'] == true,
      isActive: json['isActive'] != false,
      startDate: _toDate(json['startDate']),
      endDate: _toDate(json['endDate']),
    );
  }
}

class SavingsGoalModel {
  const SavingsGoalModel({
    required this.id,
    required this.name,
    required this.targetAmount,
    required this.currentAmount,
    required this.remaining,
    required this.percentage,
    required this.currency,
    required this.status,
    this.description = '',
    this.linkedAccountId = '',
    this.linkedAccountName = '',
    this.targetDate,
  });

  final String id;
  final String name;
  final double targetAmount;
  final double currentAmount;
  final double remaining;
  final int percentage;
  final String currency;
  final String status;
  final String description;
  final String linkedAccountId;
  final String linkedAccountName;
  final DateTime? targetDate;

  factory SavingsGoalModel.fromJson(Map<String, dynamic> json) {
    final target = _toDouble(json['targetAmount']);
    final current = _toDouble(json['currentAmount']);
    final linked = json['linkedAccountId'];
    final pct = json['percentage'] != null
        ? _toInt(json['percentage'])
        : (target > 0 ? ((current / target) * 100).round().clamp(0, 100) : 0);
    return SavingsGoalModel(
      id: (json['_id'] ?? json['id'] ?? '').toString(),
      name: (json['name'] ?? '').toString(),
      targetAmount: target,
      currentAmount: current,
      remaining: json['remaining'] != null
          ? _toDouble(json['remaining'])
          : (target - current).clamp(0, double.infinity),
      percentage: pct,
      currency: (json['currency'] ?? 'INR').toString(),
      status: (json['status'] ?? 'active').toString(),
      description: (json['description'] ?? '').toString(),
      linkedAccountId:
          linked is Map ? (linked['_id'] ?? '').toString() : (linked ?? '').toString(),
      linkedAccountName: linked is Map ? (linked['name'] ?? '').toString() : '',
      targetDate: _toDate(json['targetDate']),
    );
  }
}

class SavingsContributionModel {
  const SavingsContributionModel({
    required this.id,
    required this.type,
    required this.amount,
    this.notes = '',
    this.date,
  });

  final String id;
  final String type;
  final double amount;
  final String notes;
  final DateTime? date;

  factory SavingsContributionModel.fromJson(Map<String, dynamic> json) {
    return SavingsContributionModel(
      id: (json['_id'] ?? json['id'] ?? '').toString(),
      type: (json['type'] ?? 'deposit').toString(),
      amount: _toDouble(json['amount']),
      notes: (json['notes'] ?? '').toString(),
      date: _toDate(json['date'] ?? json['createdAt']),
    );
  }
}

class RecurringModel {
  const RecurringModel({
    required this.id,
    required this.type,
    required this.amount,
    required this.currency,
    required this.description,
    required this.frequency,
    required this.status,
    this.interval = 1,
    this.accountId = '',
    this.accountName = '',
    this.categoryId = '',
    this.categoryName = '',
    this.startDate,
    this.endDate,
    this.nextOccurrenceDate,
    this.reminderEnabled = true,
    this.reminderBeforeDays = 1,
    this.autoPostEnabled = false,
  });

  final String id;
  final String type;
  final double amount;
  final String currency;
  final String description;
  final String frequency;
  final String status;
  final int interval;
  final String accountId;
  final String accountName;
  final String categoryId;
  final String categoryName;
  final DateTime? startDate;
  final DateTime? endDate;
  final DateTime? nextOccurrenceDate;
  final bool reminderEnabled;
  final int reminderBeforeDays;
  final bool autoPostEnabled;

  factory RecurringModel.fromJson(Map<String, dynamic> json) {
    final acc = json['accountId'];
    final cat = json['categoryId'];
    return RecurringModel(
      id: (json['_id'] ?? json['id'] ?? '').toString(),
      type: (json['type'] ?? 'expense').toString(),
      amount: _toDouble(json['amount']),
      currency: (json['currency'] ?? 'INR').toString(),
      description: (json['description'] ?? '').toString(),
      frequency: (json['frequency'] ?? 'monthly').toString(),
      status: (json['status'] ?? 'active').toString(),
      interval: _toInt(json['interval'], 1),
      accountId: acc is Map ? (acc['_id'] ?? '').toString() : (acc ?? '').toString(),
      accountName: acc is Map ? (acc['name'] ?? '').toString() : '',
      categoryId: cat is Map ? (cat['_id'] ?? '').toString() : (cat ?? '').toString(),
      categoryName: cat is Map ? (cat['name'] ?? '').toString() : '',
      startDate: _toDate(json['startDate']),
      endDate: _toDate(json['endDate']),
      nextOccurrenceDate: _toDate(json['nextOccurrenceDate']),
      reminderEnabled: json['reminderEnabled'] != false,
      reminderBeforeDays: _toInt(json['reminderBeforeDays'], 1),
      autoPostEnabled: json['autoPostEnabled'] == true,
    );
  }
}

class RecurringOccurrenceModel {
  const RecurringOccurrenceModel({
    required this.id,
    required this.status,
    required this.amount,
    this.dueDate,
    this.description = '',
    this.type = 'expense',
    this.currency = 'INR',
    this.frequency = 'monthly',
    this.accountName = '',
    this.categoryName = '',
  });

  final String id;
  final String status;
  final double amount;
  final DateTime? dueDate;
  final String description;
  final String type;
  final String currency;
  final String frequency;
  final String accountName;
  final String categoryName;

  factory RecurringOccurrenceModel.fromJson(Map<String, dynamic> json) {
    final rec = json['recurringTransactionId'];
    final recMap = rec is Map<String, dynamic> ? rec : const <String, dynamic>{};
    final acc = recMap['accountId'];
    final cat = recMap['categoryId'];
    return RecurringOccurrenceModel(
      id: (json['_id'] ?? json['id'] ?? '').toString(),
      status: (json['status'] ?? 'upcoming').toString(),
      amount: _toDouble(json['amount']),
      dueDate: _toDate(json['dueDate']),
      description: (recMap['description'] ?? 'Scheduled transaction').toString(),
      type: (recMap['type'] ?? 'expense').toString(),
      currency: ((acc is Map ? acc['currency'] : null) ?? 'INR').toString(),
      frequency: (recMap['frequency'] ?? 'monthly').toString(),
      accountName: acc is Map ? (acc['name'] ?? '').toString() : '',
      categoryName: cat is Map ? (cat['name'] ?? '').toString() : '',
    );
  }
}

class NotificationModel {
  const NotificationModel({
    required this.id,
    required this.title,
    required this.message,
    required this.type,
    required this.isRead,
    this.createdAt,
  });

  final String id;
  final String title;
  final String message;
  final String type;
  final bool isRead;
  final DateTime? createdAt;

  factory NotificationModel.fromJson(Map<String, dynamic> json) {
    return NotificationModel(
      id: (json['_id'] ?? json['id'] ?? '').toString(),
      title: (json['title'] ?? 'Notification').toString(),
      message: (json['message'] ?? json['body'] ?? '').toString(),
      type: (json['type'] ?? 'info').toString(),
      isRead: json['isRead'] == true,
      createdAt: _toDate(json['createdAt']),
    );
  }
}

class DashboardSummary {
  const DashboardSummary({
    required this.baseCurrency,
    required this.totalBalance,
    required this.totalAssets,
    required this.totalLiabilities,
    required this.monthlyIncome,
    required this.monthlyExpenses,
    required this.netSavings,
    required this.savingsRate,
    required this.monthName,
    required this.accounts,
    required this.recentTransactions,
    required this.savingsGoals,
  });

  final String baseCurrency;
  final double totalBalance;
  final double totalAssets;
  final double totalLiabilities;
  final double monthlyIncome;
  final double monthlyExpenses;
  final double netSavings;
  final int savingsRate;
  final String monthName;
  final List<AccountModel> accounts;
  final List<TransactionModel> recentTransactions;
  final List<SavingsGoalModel> savingsGoals;

  factory DashboardSummary.fromJson(Map<String, dynamic> json) {
    final monthly = (json['monthly'] as Map<String, dynamic>?) ?? const {};
    final rawAccounts = (json['accounts'] as List?) ?? const [];
    final rawTx = (json['recentTransactions'] as List?) ?? const [];
    final rawGoals = (json['savingsGoals'] as List?) ?? const [];

    return DashboardSummary(
      baseCurrency: (json['baseCurrency'] ?? 'INR').toString(),
      totalBalance: _toDouble(json['totalBalance']),
      totalAssets: _toDouble(json['totalAssets']),
      totalLiabilities: _toDouble(json['totalLiabilities']),
      monthlyIncome: _toDouble(monthly['income']),
      monthlyExpenses: _toDouble(monthly['expenses']),
      netSavings: _toDouble(monthly['netSavings']),
      savingsRate: _toInt(monthly['savingsRate']),
      monthName: (monthly['monthName'] ?? 'This Month').toString(),
      accounts: rawAccounts
          .whereType<Map<String, dynamic>>()
          .map(AccountModel.fromJson)
          .toList(),
      recentTransactions: rawTx
          .whereType<Map<String, dynamic>>()
          .map(TransactionModel.fromJson)
          .toList(),
      savingsGoals: rawGoals
          .whereType<Map<String, dynamic>>()
          .map(SavingsGoalModel.fromJson)
          .toList(),
    );
  }
}
