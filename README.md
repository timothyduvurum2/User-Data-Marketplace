# 📊 User Data Marketplace

A decentralized marketplace where users can sell anonymized data streams directly to buyers on the Stacks blockchain.

## 🌟 Features

- 🏪 **Create Data Streams** - List your anonymized data for sale
- 💰 **Direct Payments** - Get paid instantly when buyers purchase access
- ⏰ **Time-Based Access** - Buyers get 1-year access to purchased data streams
- 🛡️ **Access Control** - Providers can revoke access if needed
- 💼 **Platform Fees** - Configurable platform fee (default 5%)
- 🔄 **Stream Management** - Toggle active/inactive status and update pricing

## 🚀 Quick Start

### Deploy Contract
```bash
clarinet deploy
```

### Create a Data Stream
```clarity
(contract-call? .User-Data-Marketplace create-data-stream 
  "User Behavior Analytics" 
  "Anonymized web browsing patterns from 10k users" 
  u1000000 
  "analytics")
```

### Purchase Access
```clarity
(contract-call? .User-Data-Marketplace purchase-data-stream u1)
```

### Check Access
```clarity
(contract-call? .User-Data-Marketplace has-access 'SP1ABCD... u1)
```

## 📋 Contract Functions

### 🔧 Core Functions

| Function | Description |
|----------|-------------|
| `create-data-stream` | List a new data stream for sale |
| `purchase-data-stream` | Buy access to a data stream |
| `has-access` | Check if user has access to a stream |
| `update-stream-price` | Update pricing for your stream |
| `toggle-stream-status` | Enable/disable a data stream |

### 👥 Management Functions

| Function | Description |
|----------|-------------|
| `extend-access` | Extend access period for existing purchases |
| `revoke-access` | Provider can revoke buyer access |
| `set-platform-fee` | Owner can adjust platform fee (max 20%) |
| `withdraw-fees` | Owner can withdraw accumulated fees |

## 💡 Usage Examples

### Data Provider Workflow
```clarity
;; 1. Create your data stream
(contract-call? .User-Data-Marketplace create-data-stream 
  "Social Media Insights" 
  "Anonymized engagement metrics from 50k users" 
  u2000000 
  "social")

;; 2. Update price if needed
(contract-call? .User-Data-Marketplace update-stream-price u1 u1500000)

;; 3. Disable stream temporarily
(contract-call? .User-Data-Marketplace toggle-stream-status u1)
```

### Data Buyer Workflow
```clarity
;; 1. Check stream details
(contract-call? .User-Data-Marketplace get-data-stream u1)

;; 2. Purchase access
(contract-call? .User-Data-Marketplace purchase-data-stream u1)

;; 3. Verify access
(contract-call? .User-Data-Marketplace has-access tx-sender u1)

;; 4. Extend access later
(contract-call? .User-Data-Marketplace extend-access u1)
```

## 🏗️ Data Structure

### Data Stream
- `provider` - Stream creator's principal
- `title` - Stream title (64 chars max)
- `description` - Detailed description (256 chars max)  
- `price` - Price in microSTX
- `category` - Data category (32 chars max)
- `active` - Whether stream is available for purchase
- `created-at` - Creation block height
- `total-sales` - Number of purchases

### Purchase Record
- `buyer` - Purchaser's principal
- `stream-id` - ID of purchased stream
- `purchased-at` - Purchase block height
- `expires-at` - Access expiration block height (1 year from purchase)

## 🔒 Security Features

- ✅ Only stream providers can modify their streams
- ✅ Only contract owner can adjust platform fees
- ✅ Access automatically expires after 1 year
- ✅ Providers can revoke access if needed
- ✅ Secure STX transfers with proper error handling

## 💰 Economic Model

- **Platform Fee**: 5% (configurable by owner, max 20%)
- **Access Duration**: 52,560 blocks (~1 year)
- **Payment Flow**: Buyer → 95% Provider + 5% Platform

## 🧪 Testing

Run tests with:
```bash
clarinet test
```

## 📄 License

MIT License - Build amazing data marketplaces! 🚀
