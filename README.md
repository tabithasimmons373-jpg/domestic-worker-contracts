## Overview

This Clarity smart contract provides a decentralized platform for creating and managing domestic worker employment agreements. It handles wage calculations, tracks work hours, manages leave entitlements, and automates payment enforcement based on agreed terms.

## Features

### Core Functionality
- **Agreement Creation**: Employers can create employment agreements specifying hourly wage rates, standard work hours, and leave entitlements
- **Work Hour Tracking**: Record daily work hours with automatic validation against agreed terms
- **Automated Payment Calculation**: Calculate wages based on logged hours and wage rates
- **Leave Management**: Track annual leave, sick leave, and other time-off entitlements
- **Payment Enforcement**: Process payments with built-in verification and approval workflows
- **Agreement Amendments**: Update terms with mutual consent from both parties
- **Dispute Tracking**: Log and manage disputes with resolution mechanisms

### Security Features
- Role-based access control (employer and worker roles)
- Agreement status management (draft, active, suspended, terminated)
- Payment verification and approval system
- Immutable work hour records
- Transparent leave balance tracking

## Contract Structure

### Data Maps
- `agreements`: Core employment agreement details
- `work-logs`: Daily work hour records
- `leave-balances`: Current leave day entitlements
- `payment-records`: Historical payment transactions
- `dispute-records`: Logged disputes and resolutions

### Public Functions
- `create-agreement`: Initialize a new employment agreement
- `log-work-hours`: Record daily work hours
- `calculate-wages`: Compute payment due based on hours worked
- `process-payment`: Execute wage payment
- `request-leave`: Submit leave request
- `approve-leave`: Approve or reject leave requests
- `update-agreement-terms`: Modify agreement details with consent
- `suspend-agreement`: Temporarily pause agreement
- `terminate-agreement`: End employment relationship
- `log-dispute`: Record a dispute
- `resolve-dispute`: Close dispute with resolution

### Read-Only Functions
- `get-agreement`: Retrieve agreement details
- `get-work-log`: Fetch work hour records
- `get-leave-balance`: Check remaining leave days
- `get-payment-history`: View payment records
- `calculate-total-hours`: Sum hours for a period
- `get-outstanding-wages`: Calculate unpaid wages

## Data Types

### Agreement Structure
- Agreement ID
- Employer principal
- Worker principal
- Hourly wage rate (in micro-STX)
- Standard hours per day
- Standard days per week
- Annual leave days
- Sick leave days
- Agreement status
- Start date
- End date (optional)

### Work Log Structure
- Log ID
- Agreement ID
- Work date
- Hours worked
- Overtime hours
- Status (pending, approved, disputed)

### Leave Request Structure
- Request ID
- Leave type (annual, sick, unpaid)
- Start date
- End date
- Days requested
- Approval status

## Usage

### For Employers

1. **Create Agreement**: Call `create-agreement` with worker address, wage rate, and terms
2. **Approve Work Hours**: Review and approve logged work hours
3. **Process Payments**: Execute wage payments based on approved hours
4. **Manage Leave**: Approve or reject leave requests
5. **Amend Terms**: Update agreement details as needed

### For Workers

1. **Log Hours**: Record daily work hours using `log-work-hours`
2. **Request Leave**: Submit leave requests for approval
3. **Track Wages**: Check outstanding wages owed
4. **View Balances**: Monitor leave day balances
5. **Raise Disputes**: Log disputes when necessary

## Technical Specifications

- **Blockchain**: Stacks (Bitcoin L2)
- **Language**: Clarity
- **Contract Type**: Single-contract system
- **No External Dependencies**: No cross-contract calls or traits

## Configuration

Edit `Clarinet.toml` to configure:
- Contract deployment settings
- Network parameters
- Testing configurations

## Development

```bash
# Check contract syntax
clarinet check

# Run tests
clarinet test

# Open Clarinet console
clarinet console
```

## Security Considerations

- All wage rates stored in micro-STX (1 STX = 1,000,000 micro-STX)
- Maximum work hours per day: 24 hours
- Leave balances cannot go negative
- Payments require agreement to be in active status
- Both parties can initiate disputes
- Agreement termination is irreversible

## License

MIT License
