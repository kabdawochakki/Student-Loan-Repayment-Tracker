# 🎓 Student Loan Repayment Tracker

> A comprehensive Clarity smart contract for managing and tracking student loan repayments on the Stacks blockchain.

## 📋 Overview

The Student Loan Repayment Tracker is a decentralized smart contract that enables borrowers to create, manage, and track their student loan repayments with full transparency and automated calculations. Built on Stacks using Clarity, this contract provides a trustless environment for loan management.

## ✨ Features

### 🏦 Core Loan Management
- **Create Loans**: Set up new student loans with customizable terms
- **Make Payments**: Process loan payments with automatic interest/principal allocation
- **Track Progress**: Monitor loan repayment progress and completion status
- **Payment History**: Complete historical record of all payments

### 📊 Advanced Analytics
- **Loan Summaries**: Detailed loan information and progress tracking
- **Payment Analytics**: Average payments, completion percentage, and more
- **Total Debt Calculation**: Calculate total outstanding debt across all loans
- **Due Date Tracking**: Monitor next payment due dates

### 🔒 Security Features
- **Owner Authorization**: Only loan owners can make payments
- **Input Validation**: Comprehensive validation for all parameters
- **Error Handling**: Clear error codes and messages
- **Status Management**: Track loan status (active/paid)

## 🚀 Quick Start

### Prerequisites
- [Clarinet](https://docs.hiro.so/stacks/clarinet) installed
- Node.js and npm for testing
- Stacks wallet for interaction

### Installation

1. **Clone the repository**:
   ```bash
   git clone <repository-url>
   cd Student-Loan-Repayment-Tracker
   ```

2. **Install dependencies**:
   ```bash
   npm install
   ```

3. **Check contract syntax**:
   ```bash
   clarinet check
   ```

4. **Run tests**:
   ```bash
   npm test
   ```

## 📚 Contract Functions

### 🔧 Public Functions

#### `create-loan`
Create a new student loan with specified terms.

```clarity
(create-loan (amount uint) (interest-rate uint) (term-months uint))
```

**Parameters**:
- `amount`: Loan principal amount (in microSTX)
- `interest-rate`: Annual interest rate in basis points (e.g., 500 = 5%)
- `term-months`: Loan term in months (max 360)

**Returns**: Loan ID on success

#### `make-payment`
Make a payment towards an existing loan.

```clarity
(make-payment (loan-id uint) (payment-amount uint))
```

**Parameters**:
- `loan-id`: ID of the loan to pay
- `payment-amount`: Payment amount (in microSTX)

**Returns**: Payment details including interest/principal breakdown

#### `update-loan-status`
Update the status of a loan (owner or borrower only).

```clarity
(update-loan-status (loan-id uint) (new-status (string-ascii 20)))
```

#### `calculate-payoff-amount`
Calculate the total amount needed to pay off a loan.

```clarity
(calculate-payoff-amount (loan-id uint))
```

### 📖 Read-Only Functions

#### `get-loan`
Retrieve complete loan information.

```clarity
(get-loan (loan-id uint))
```

#### `get-loan-summary`
Get detailed loan summary with calculated metrics.

```clarity
(get-loan-summary (loan-id uint))
```

#### `get-user-loans`
Get all loan IDs for a specific user.

```clarity
(get-user-loans (user principal))
```

#### `get-total-debt`
Calculate total outstanding debt for a user.

```clarity
(get-total-debt (user principal))
```

#### `get-next-payment-due`
Get next payment due information for a loan.

```clarity
(get-next-payment-due (loan-id uint))
```

#### `get-contract-stats`
Get overall contract statistics.

```clarity
(get-contract-stats)
```

## 💡 Usage Examples

### Creating a Student Loan

```clarity
;; Create a $50,000 loan at 5% APR for 10 years
(contract-call? .student-loan-tracker create-loan u50000000000 u500 u120)
```

### Making a Payment

```clarity
;; Make a $500 payment on loan #1
(contract-call? .student-loan-tracker make-payment u1 u500000000)
```

### Checking Loan Status

```clarity
;; Get complete loan information
(contract-call? .student-loan-tracker get-loan u1)

;; Get loan summary with analytics
(contract-call? .student-loan-tracker get-loan-summary u1)
```

## 🔍 Data Structures

### Loan Record
```clarity
{
  borrower: principal,
  original-amount: uint,
  remaining-balance: uint,
  interest-rate: uint,
  monthly-payment: uint,
  start-block: uint,
  term-months: uint,
  status: (string-ascii 20),
  created-at: uint
}
```

### Payment Record
```clarity
{
  loan-id: uint,
  borrower: principal,
  amount: uint,
  payment-date: uint,
  interest-portion: uint,
  principal-portion: uint,
  remaining-balance: uint
}
```

## ⚠️ Error Codes

| Code | Constant | Description |
|------|----------|-------------|
| u100 | `ERR_UNAUTHORIZED` | Caller not authorized |
| u101 | `ERR_LOAN_NOT_FOUND` | Loan ID does not exist |
| u102 | `ERR_INVALID_AMOUNT` | Invalid amount provided |
| u103 | `ERR_LOAN_ALREADY_EXISTS` | Loan already exists |
| u104 | `ERR_PAYMENT_NOT_FOUND` | Payment record not found |
| u105 | `ERR_LOAN_FULLY_PAID` | Loan is already paid off |
| u106 | `ERR_INSUFFICIENT_BALANCE` | Insufficient balance |
| u107 | `ERR_INVALID_INTEREST_RATE` | Interest rate exceeds maximum |

## 🧮 Interest Calculation

The contract uses standard amortization formulas:

- **Monthly Interest Rate**: `annual_rate / 1200`
- **Monthly Payment**: Uses compound interest formula for fixed payments
- **Interest Portion**: `remaining_balance × monthly_rate`
- **Principal Portion**: `payment_amount - interest_portion`

## 🛡️ Security Considerations

- ✅ Only loan borrowers can make payments
- ✅ Input validation on all parameters
- ✅ Maximum loan term enforced (30 years)
- ✅ Maximum interest rate enforced (50%)
- ✅ Protection against integer overflow
- ✅ Proper error handling throughout

## 📝 Testing

Run the comprehensive test suite:

```bash
npm test
```

Tests cover:
- Loan creation with various parameters
- Payment processing and calculations
- Error conditions and edge cases
- Analytics and summary functions
- Authorization and security

## 🤝 Contributing

1. Fork the repository
2. Create a feature branch
3. Make your changes
4. Add tests for new functionality
5. Ensure all tests pass
6. Submit a pull request

## 📄 License

This project is open source and available under the [MIT License](LICENSE).

## 🔗 Links

- [Stacks Documentation](https://docs.stacks.co/)
- [Clarity Language Reference](https://docs.stacks.co/clarity/)
- [Clarinet Documentation](https://docs.hiro.so/stacks/clarinet)

---

**Built with ❤️ on Stacks**

# Student Loan Repayment Tracker

