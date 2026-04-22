# Budget Limiting Feature - Setup & Integration Guide

## Overview
This document describes the newly implemented budget limiting feature for Spensr, which includes:
- **Overall Budget Limits**: Set a maximum spending limit for the entire month
- **Per-Category Budget Limits**: Set individual budget limits for each expense category
- **Alerts & Notifications**: Receive alerts when approaching or exceeding budget thresholds

## Backend Implementation

### New Files Created

#### 1. **`backend/models/budget.model.js`**
MongoDB schema for storing budget data with fields:
- `email`: User identifier (unique per budget)
- `category`: Budget category (null = overall budget)
- `limitAmount`: Budget limit in Rs.
- `monthYear`: Budget period in format "YYYY-MM"
- `alertThreshold`: Alert percentage (default 80%)
- `alertsEnabled`: Boolean to enable/disable alerts
- `spent`: Current spending in this period
- `alertSent`: Tracks if alert has been sent

#### 2. **`backend/controllers/budget.controller.js`**
Contains main business logic:
- `createBudget()`: Create new overall or category budget
- `getBudgets()`: Fetch all budgets for a user in a month
- `updateBudget()`: Update budget limit, threshold, or alert settings
- `deleteBudget()`: Remove a budget
- `getBudgetSummary()`: Get budget status with remaining/exceeded amounts
- `checkBudgetLimit()`: Pre-check if transaction will exceed budget

**Key Features:**
- Automatic calculation of spent amounts from transactions
- Real-time budget status updates
- Alert notifications when budget limits approached/exceeded
- Validation and error handling

#### 3. **`backend/routes/budget.routes.js`**
API endpoints:
```
POST   /api/budgets              - Create budget
GET    /api/budgets              - Get all budgets
GET    /api/budgets/summary      - Get budget summary
PUT    /api/budgets/:id          - Update budget
DELETE /api/budgets/:id          - Delete budget
POST   /api/budgets/check        - Check before transaction
```

#### 4. **Integration with `backend/server.js`**
Added budget routes to express app:
```javascript
app.use("/api", budgetRoutes);
```

### Backend API Usage

**Create Overall Budget:**
```bash
POST /api/budgets
{
  "email": "user@example.com",
  "limitAmount": 50000,
  "alertThreshold": 80,
  "alertsEnabled": true
}
```

**Create Category Budget:**
```bash
POST /api/budgets
{
  "email": "user@example.com",
  "category": "Food",
  "limitAmount": 10000,
  "alertThreshold": 75,
  "alertsEnabled": true
}
```

**Check Before Transaction:**
```bash
POST /api/budgets/check
{
  "email": "user@example.com",
  "category": "Food",
  "amount": 500
}

Response:
{
  "canProceed": true,
  "issues": []
}

// Or if budget exceeded:
{
  "canProceed": false,
  "issues": [
    {
      "type": "category_exceeded",
      "category": "Food",
      "message": "...",
      "current": 9800,
      "limit": 10000,
      "projected": 10300
    }
  ]
}
```

## Frontend Implementation

### New Files Created

#### 1. **`lib/screen/text_transaction/viewmodel/budget_model.dart`**
Dart model class for budgets with:
- JSON serialization/deserialization
- Helper properties: `percentageUsed`, `remaining`, `isExceeded`, `isNearLimit`
- `copyWith()` for immutable updates

#### 2. **`lib/services/budget_service.dart`**
Provider/ChangeNotifier service for budget management:
- `fetchBudgets()`: Load budgets from API
- `createBudget()`: Create new budget
- `updateBudget()`: Update existing budget
- `deleteBudget()`: Delete budget
- `checkBudgetLimit()`: Pre-check before transaction
- `getBudgetSummary()`: Get formatted summary

**Usage:**
```dart
// In your widget
Consumer<BudgetService>(
  builder: (context, budgetService, _) {
    // Access budgets via budgetService.budgets
    // Access overall budget via budgetService.overallBudget
    // Access category budgets via budgetService.categoryBudgets
  }
)
```

#### 3. **`lib/screen/budget_management_screen.dart`**
Full-featured UI screen for managing budgets:
- View all budgets with progress bars
- Create new overall and category budgets
- Edit existing budgets
- Delete budgets
- Visual indicators for budget status (green/orange/red)

**Integration:**
```dart
// Navigate to budget management
Navigator.push(
  context,
  MaterialPageRoute(
    builder: (_) => BudgetManagementScreen(email: userEmail),
  ),
);
```

#### 4. **`lib/screen/budget_summary_widget.dart`**
Compact widget to display budget summary on home screen:
- Shows all budgets in horizontal scrollable chips
- Color-coded by status (green/orange/red)
- Displays percentage and current/limit amounts

**Usage:**
```dart
Column(
  children: [
    BudgetSummaryWidget(email: userEmail),
    // ... other widgets
  ],
)
```

#### 5. **`lib/screen/budget_check_dialog.dart`**
Dialog component to warn users before exceeding budget:
- Shows which budgets would be exceeded
- Displays projected vs. limit amounts
- Allows proceeding anyway with warning

**Usage:**
```dart
// Before creating transaction
final canProceed = await showDialog(
  context: context,
  builder: (_) => BudgetCheckDialog(
    email: email,
    category: category,
    amount: amount,
    onProceed: () => createTransaction(),
    onCancel: () {},
  ),
);
```

## Integration Steps

### 1. Update main.dart
Add BudgetService to your providers:

```dart
MultiProvider(
  providers: [
    ChangeNotifierProvider(create: (_) => BudgetService()),
    // ... other providers
  ],
  child: MyApp(),
)
```

### 2. Add Budget Management to Settings
Navigate to budget management from your settings screen:

```dart
ListTile(
  title: Text('Budget Limits'),
  onTap: () => Navigator.push(
    context,
    MaterialPageRoute(
      builder: (_) => BudgetManagementScreen(email: userEmail),
    ),
  ),
)
```

### 3. Integrate Budget Check in Transaction Creation
Before saving a transaction:

```dart
// In your add transaction function
if (selectedCategory != null) {
  final result = await context.read<BudgetService>().checkBudgetLimit(
    email: userEmail,
    category: selectedCategory,
    amount: amount,
  );
  
  if (!result['canProceed']) {
    // Show warning dialog
    showDialog(
      context: context,
      builder: (_) => BudgetCheckDialog(
        email: userEmail,
        category: selectedCategory,
        amount: amount,
        onProceed: () => _saveTransaction(),
        onCancel: () => Navigator.pop(context),
      ),
    );
    return;
  }
}

// Proceed with transaction
await transactionService.addTransaction(...);
```

### 4. Display Budget Summary on Home Screen
Add budget summary widget to your home screen:

```dart
SingleChildScrollView(
  child: Column(
    children: [
      BudgetSummaryWidget(email: userEmail),
      // ... other content
    ],
  ),
)
```

### 5. Add Navigation Option in App Menu
Add a menu item or button to navigate to budget management screen.

## Features & Benefits

✅ **Overall Budgets**: Set a total monthly spending limit
✅ **Category Budgets**: Set limits per expense category
✅ **Smart Alerts**: Notify users when approaching budget limit
✅ **Pre-Transaction Checks**: Warn before exceeding budget
✅ **Visual Indicators**: Green (safe) → Orange (warning) → Red (exceeded)
✅ **Flexible Thresholds**: Customize alert percentage (1-100%)
✅ **Real-time Updates**: Budgets update automatically based on transactions
✅ **Month-based**: Separate budgets for each month

## API Workflow

```
1. User sets budget
   → POST /api/budgets (create)

2. User adds transaction
   → POST /api/budgets/check (pre-flight)
   → If exceeded, show warning
   → POST /api/transactions (add transaction)
   → Budget.spent is recalculated automatically
   → Alert notification sent if threshold reached

3. User views budgets
   → GET /api/budgets (all budgets)
   → GET /api/budgets/summary (formatted summary)

4. User edits/deletes
   → PUT /api/budgets/:id (update)
   → DELETE /api/budgets/:id (delete)
```

## Error Handling

- Invalid budget limit amounts are rejected
- Alert threshold must be between 1-100%
- Budget creation returns 409 if budget already exists for that period
- All operations include proper error messages

## Future Enhancements

- Budget recommendations based on spending patterns
- Monthly budget reports and analytics
- Budget rollover settings (carry over unused amount to next month)
- Custom fiscal year support
- Multi-currency support
- Recurring budget templates

## Database Indexes

Budget model includes compound index on (email, monthYear, category) for efficient querying.

---

**Created**: April 2026
**Status**: Production Ready
