import '../models/finlab_models.dart';
import 'api_client.dart';

/// Typed wrapper around FinLab's finance, profile, and notification endpoints.
class FinanceService {
  const FinanceService(this._client);

  final ApiClient _client;

  Future<DashboardSummary> getDashboardSummary() async {
    final res = await _client.get('/dashboard/summary');
    return DashboardSummary.fromJson(
      (res['data'] as Map<String, dynamic>?) ?? const {},
    );
  }

  // --- Accounts ---

  Future<List<AccountModel>> getAccounts({bool isArchived = false}) async {
    final res = await _client.get(
      '/accounts',
      query: {'isArchived': isArchived ? 'true' : 'false'},
    );
    final raw = (res['data'] as List?) ?? const [];
    return raw
        .whereType<Map<String, dynamic>>()
        .map(AccountModel.fromJson)
        .toList();
  }

  Future<AccountModel> createAccount({
    required String name,
    required String type,
    required String currency,
    required double openingBalance,
    String description = '',
    bool isDefault = false,
  }) async {
    final res = await _client.post(
      '/accounts',
      body: {
        'name': name.trim(),
        'type': type,
        'currency': currency.toUpperCase(),
        'openingBalance': openingBalance,
        'description': description.trim(),
        'isDefault': isDefault,
      },
    );
    return AccountModel.fromJson(
      (res['data'] as Map<String, dynamic>?) ?? const {},
    );
  }

  Future<void> updateAccount({
    required String id,
    required String name,
    required String type,
    required String currency,
    required String description,
    required bool isDefault,
  }) async {
    await _client.put(
      '/accounts/$id',
      body: {
        'name': name.trim(),
        'type': type,
        'currency': currency.toUpperCase(),
        'description': description.trim(),
        'isDefault': isDefault,
      },
    );
  }

  Future<void> toggleArchiveAccount(String id) async {
    await _client.patch('/accounts/$id/archive');
  }

  Future<void> adjustAccountBalance({
    required String id,
    required double newBalance,
    required String reason,
  }) async {
    await _client.post(
      '/accounts/$id/adjust-balance',
      body: {
        'newBalance': newBalance,
        'reason': reason.trim().isEmpty
            ? 'Manual balance reconciliation'
            : reason.trim(),
      },
    );
  }

  // --- Transactions ---

  Future<List<TransactionModel>> getTransactions({
    String? type,
    String? search,
    bool isDeleted = false,
    int limit = 50,
  }) async {
    final query = <String, String>{
      'limit': '$limit',
      'isDeleted': isDeleted ? 'true' : 'false',
    };
    if (type != null && type.isNotEmpty && type != 'all') {
      query['type'] = type;
    }
    if (search != null && search.trim().isNotEmpty) {
      query['search'] = search.trim();
    }
    final res = await _client.get('/transactions', query: query);
    final raw = (res['data'] as List?) ?? const [];
    return raw
        .whereType<Map<String, dynamic>>()
        .map(TransactionModel.fromJson)
        .toList();
  }

  Future<void> createTransaction({
    required String type,
    required double amount,
    required String currency,
    required String accountId,
    String? destinationAccountId,
    double? destinationAmount,
    String? categoryId,
    String? originalTransactionId,
    required String description,
    required DateTime transactionDate,
    String paymentMethod = 'other',
    String notes = '',
    List<String> tags = const [],
  }) async {
    await _client.post(
      '/transactions',
      body: {
        'type': type,
        'amount': amount,
        'currency': currency.toUpperCase(),
        'accountId': accountId,
        if (type == 'transfer' &&
            destinationAccountId != null &&
            destinationAccountId.isNotEmpty)
          'destinationAccountId': destinationAccountId,
        if (type == 'transfer' && destinationAmount != null)
          'destinationAmount': destinationAmount,
        if ((type == 'income' || type == 'expense') &&
            categoryId != null &&
            categoryId.isNotEmpty)
          'categoryId': categoryId,
        if (type == 'refund' &&
            originalTransactionId != null &&
            originalTransactionId.isNotEmpty)
          'originalTransactionId': originalTransactionId,
        'description': description.trim(),
        'transactionDate': transactionDate.toIso8601String(),
        'paymentMethod': paymentMethod,
        'notes': notes.trim(),
        'tags': tags,
      },
    );
  }

  Future<void> updateTransaction({
    required String id,
    required double amount,
    required String accountId,
    String? destinationAccountId,
    String? categoryId,
    required String description,
    required DateTime transactionDate,
    required String paymentMethod,
    required String notes,
    required List<String> tags,
  }) async {
    await _client.put(
      '/transactions/$id',
      body: {
        'amount': amount,
        'accountId': accountId,
        if (destinationAccountId != null && destinationAccountId.isNotEmpty)
          'destinationAccountId': destinationAccountId,
        if (categoryId != null && categoryId.isNotEmpty)
          'categoryId': categoryId,
        'description': description.trim(),
        'transactionDate': transactionDate.toIso8601String(),
        'paymentMethod': paymentMethod,
        'notes': notes.trim(),
        'tags': tags,
      },
    );
  }

  Future<void> deleteTransaction(String id) async {
    await _client.delete('/transactions/$id');
  }

  Future<void> restoreTransaction(String id) async {
    await _client.patch('/transactions/$id/restore');
  }

  // --- Budgets ---

  Future<List<BudgetModel>> getBudgets() async {
    final res = await _client.get('/budgets');
    final raw = (res['data'] as List?) ?? const [];
    return raw
        .whereType<Map<String, dynamic>>()
        .map(BudgetModel.fromJson)
        .toList();
  }

  Future<void> createBudget({
    required String name,
    required String type,
    String? categoryId,
    required double amount,
    required String currency,
    String period = 'monthly',
    DateTime? startDate,
    DateTime? endDate,
    bool rolloverEnabled = false,
  }) async {
    await _client.post(
      '/budgets',
      body: {
        'name': name.trim(),
        'type': type,
        if (type == 'category' && categoryId != null) 'categoryId': categoryId,
        'amount': amount,
        'currency': currency.toUpperCase(),
        'period': period,
        if (startDate != null) 'startDate': startDate.toIso8601String(),
        if (endDate != null) 'endDate': endDate.toIso8601String(),
        'rolloverEnabled': rolloverEnabled,
      },
    );
  }

  Future<void> updateBudget({
    required String id,
    required String name,
    required String type,
    String? categoryId,
    required double amount,
    required String period,
    required bool rolloverEnabled,
    required bool isActive,
  }) async {
    await _client.put(
      '/budgets/$id',
      body: {
        'name': name.trim(),
        'type': type,
        if (type == 'category' && categoryId != null) 'categoryId': categoryId,
        'amount': amount,
        'period': period,
        'rolloverEnabled': rolloverEnabled,
        'isActive': isActive,
      },
    );
  }

  Future<void> deleteBudget(String id) async {
    await _client.delete('/budgets/$id');
  }

  // --- Categories ---

  Future<List<CategoryModel>> getCategories({String? type}) async {
    final res = await _client.get(
      '/categories',
      query: type != null ? {'type': type} : null,
    );
    final raw = (res['data'] as List?) ?? const [];
    return raw
        .whereType<Map<String, dynamic>>()
        .map(CategoryModel.fromJson)
        .toList();
  }

  Future<void> createCategory({
    required String name,
    required String type,
    String color = '#1E5658',
  }) async {
    await _client.post(
      '/categories',
      body: {
        'name': name.trim(),
        'type': type,
        'color': color,
      },
    );
  }

  Future<void> updateCategory({
    required String id,
    required String name,
    required String color,
  }) async {
    await _client.put(
      '/categories/$id',
      body: {
        'name': name.trim(),
        'color': color,
      },
    );
  }

  Future<void> deleteCategory(String id) async {
    await _client.delete('/categories/$id');
  }

  // --- Savings Goals ---

  Future<List<SavingsGoalModel>> getSavingsGoals() async {
    final res = await _client.get('/savings');
    final raw = (res['data'] as List?) ?? const [];
    return raw
        .whereType<Map<String, dynamic>>()
        .map(SavingsGoalModel.fromJson)
        .toList();
  }

  Future<void> createSavingsGoal({
    required String name,
    required double targetAmount,
    required String currency,
    String description = '',
    String? linkedAccountId,
    DateTime? targetDate,
  }) async {
    await _client.post(
      '/savings',
      body: {
        'name': name.trim(),
        'targetAmount': targetAmount,
        'currency': currency.toUpperCase(),
        'description': description.trim(),
        if (linkedAccountId != null && linkedAccountId.isNotEmpty)
          'linkedAccountId': linkedAccountId,
        if (targetDate != null) 'targetDate': targetDate.toIso8601String(),
      },
    );
  }

  Future<void> updateSavingsGoal({
    required String id,
    String? name,
    String? description,
    double? targetAmount,
    String? linkedAccountId,
    DateTime? targetDate,
    bool clearTargetDate = false,
    String? status,
  }) async {
    await _client.put(
      '/savings/$id',
      body: {
        if (name != null) 'name': name.trim(),
        if (description != null) 'description': description.trim(),
        if (targetAmount != null) 'targetAmount': targetAmount,
        if (linkedAccountId != null)
          'linkedAccountId': linkedAccountId.isEmpty ? null : linkedAccountId,
        if (clearTargetDate)
          'targetDate': null
        else if (targetDate != null)
          'targetDate': targetDate.toIso8601String(),
        if (status != null) 'status': status,
      },
    );
  }

  Future<void> recordGoalContribution({
    required String goalId,
    required double amount,
    String type = 'deposit',
    String notes = '',
    DateTime? date,
  }) async {
    await _client.post(
      '/savings/$goalId/contributions',
      body: {
        'type': type,
        'amount': amount,
        if (notes.trim().isNotEmpty) 'notes': notes.trim(),
        if (date != null) 'date': date.toIso8601String(),
      },
    );
  }

  Future<List<SavingsContributionModel>> getGoalHistory(String goalId) async {
    final res = await _client.get('/savings/$goalId/history');
    final data = (res['data'] as Map<String, dynamic>?) ?? const {};
    final raw = (data['contributions'] as List?) ?? const [];
    return raw
        .whereType<Map<String, dynamic>>()
        .map(SavingsContributionModel.fromJson)
        .toList();
  }

  Future<void> deleteSavingsGoal(String id) async {
    await _client.delete('/savings/$id');
  }

  // --- Recurring Transactions ---

  Future<List<RecurringModel>> getRecurringTransactions() async {
    final res = await _client.get('/recurring');
    final raw = (res['data'] as List?) ?? const [];
    return raw
        .whereType<Map<String, dynamic>>()
        .map(RecurringModel.fromJson)
        .toList();
  }

  Future<void> createRecurringTransaction({
    required String type,
    required double amount,
    required String currency,
    required String accountId,
    required String categoryId,
    required String description,
    String frequency = 'monthly',
    int interval = 1,
    DateTime? startDate,
    DateTime? endDate,
    bool reminderEnabled = true,
    int reminderBeforeDays = 1,
    bool autoPostEnabled = false,
  }) async {
    await _client.post(
      '/recurring',
      body: {
        'type': type,
        'amount': amount,
        'currency': currency.toUpperCase(),
        'accountId': accountId,
        'categoryId': categoryId,
        'description': description.trim(),
        'frequency': frequency,
        'interval': interval,
        if (startDate != null) 'startDate': startDate.toIso8601String(),
        if (endDate != null) 'endDate': endDate.toIso8601String(),
        'reminderEnabled': reminderEnabled,
        'reminderBeforeDays': reminderBeforeDays,
        'autoPostEnabled': autoPostEnabled,
      },
    );
  }

  Future<void> updateRecurringTransaction({
    required String id,
    required String type,
    required double amount,
    required String currency,
    required String accountId,
    required String categoryId,
    required String description,
    required String frequency,
    required int interval,
    DateTime? startDate,
    DateTime? endDate,
    bool clearEndDate = false,
    required bool autoPostEnabled,
  }) async {
    await _client.put(
      '/recurring/$id',
      body: {
        'type': type,
        'amount': amount,
        'currency': currency.toUpperCase(),
        'accountId': accountId,
        'categoryId': categoryId,
        'description': description.trim(),
        'frequency': frequency,
        'interval': interval,
        if (startDate != null) 'startDate': startDate.toIso8601String(),
        if (clearEndDate)
          'endDate': null
        else if (endDate != null)
          'endDate': endDate.toIso8601String(),
        'autoPostEnabled': autoPostEnabled,
      },
    );
  }

  Future<void> deleteRecurringTransaction(String id) async {
    await _client.delete('/recurring/$id');
  }

  Future<List<RecurringOccurrenceModel>> getRecurringOccurrences({
    String? status,
  }) async {
    final res = await _client.get(
      '/recurring/occurrences',
      query: status != null && status.isNotEmpty && status != 'all'
          ? {'status': status}
          : null,
    );
    final raw = (res['data'] as List?) ?? const [];
    return raw
        .whereType<Map<String, dynamic>>()
        .map(RecurringOccurrenceModel.fromJson)
        .toList();
  }

  Future<void> postRecurringOccurrence(String occurrenceId) async {
    await _client.post('/recurring/occurrences/$occurrenceId/post');
  }

  // --- Notifications ---

  Future<({List<NotificationModel> items, int unreadCount})>
      getNotifications() async {
    final res = await _client.get('/notifications');
    final data = (res['data'] as Map<String, dynamic>?) ?? const {};
    final rawItems = (data['items'] as List?) ?? const [];
    final items = rawItems
        .whereType<Map<String, dynamic>>()
        .map(NotificationModel.fromJson)
        .toList();
    final unread = (data['unreadCount'] as num?)?.toInt() ??
        items.where((n) => !n.isRead).length;
    return (items: items, unreadCount: unread);
  }

  Future<void> markNotificationRead(String id) async {
    await _client.patch('/notifications/$id/read');
  }

  Future<void> markAllNotificationsRead() async {
    await _client.post('/notifications/mark-all-read');
  }

  Future<void> deleteNotification(String id) async {
    await _client.delete('/notifications/$id');
  }

  // --- Settings & Auth Password ---

  Future<Map<String, dynamic>> getSettings() async {
    final res = await _client.get('/settings');
    return (res['data'] as Map<String, dynamic>?) ?? const {};
  }

  Future<void> updateProfile({
    required String firstName,
    required String lastName,
    String? phone,
  }) async {
    await _client.patch(
      '/settings/profile',
      body: {
        'firstName': firstName.trim(),
        'lastName': lastName.trim(),
        'phone': phone?.trim() ?? '',
      },
    );
  }

  Future<void> updatePreferences({
    required String baseCurrency,
    String? country,
    String? timezone,
    String? language,
    String? weekStartsOn,
  }) async {
    await _client.patch(
      '/settings/preferences',
      body: {
        'baseCurrency': baseCurrency.trim().toUpperCase(),
        if (country != null && country.isNotEmpty) 'country': country.trim(),
        if (timezone != null && timezone.isNotEmpty) 'timezone': timezone.trim(),
        if (language != null && language.isNotEmpty) 'language': language.trim(),
        if (weekStartsOn != null && weekStartsOn.isNotEmpty)
          'weekStartsOn': weekStartsOn,
      },
    );
  }

  Future<void> changePassword({
    required String currentPassword,
    required String newPassword,
  }) async {
    await _client.post(
      '/auth/change-password',
      body: {
        'currentPassword': currentPassword,
        'newPassword': newPassword,
      },
    );
  }

  Future<void> deleteAccount() async {
    await _client.post('/settings/delete-account');
  }
}
