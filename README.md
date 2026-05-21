# Telecom Company Database Management System

[![Database](https://img.shields.io/badge/Database-Microsoft%20SQL%20Server-red?style=for-the-badge&logo=microsoft-sql-server)](https://www.microsoft.com/en-us/sql-server/)
[![Language](https://img.shields.io/badge/Language-T--SQL-blue?style=for-the-badge)](https://docs.microsoft.com/en-us/sql/t-sql/)
[![Status](https://img.shields.io/badge/Status-Production--Ready-success?style=for-the-badge)](https://github.com/Garjoox/Some-net)

A high-performance, scalable, and enterprise-grade relational database schema for a **Telecom Company Database Management System** implemented in **Microsoft SQL Server (T-SQL)**. 

This repository contains the complete schema creation script (`telecom_db_schema.sql`) equipped with structured constraints, custom indexes designed for multi-million row datasets, self-referential integrity, and automated seeding scripts.

---

## 📐 Database Schema Architecture

The database structure is designed to support core telecommunication operations: subscriber management, data/voice plan offerings, subscription tracking, Call Detail Records (CDR), and Mobile Money financial transactions.

```mermaid
erDiagram
    CUSTOMERS ||--o{ SUBSCRIPTIONS : "has"
    CUSTOMERS ||--o{ MOBILE_MONEY : "sends/receives"
    PLANS ||--o{ SUBSCRIPTIONS : "applies to"
    
    CUSTOMERS {
        int CustomerID PK
        nvarchar FullName
        nvarchar PhoneNumber UK
        nvarchar Status "Active | Suspended"
    }
    
    PLANS {
        int PlanID PK
        nvarchar PlanName
        decimal Price
        int DataGB
    }
    
    SUBSCRIPTIONS {
        int SubID PK
        int CustomerID FK
        int PlanID FK
        datetime ActivationDate
    }
    
    CALL_RECORDS {
        bigint CallID PK
        nvarchar SenderNumber
        nvarchar ReceiverNumber
        int DurationSeconds
        datetime CallDate
    }
    
    MOBILE_MONEY {
        bigint TxID PK
        int SenderID FK
        int ReceiverID FK
        decimal Amount
        datetime TxDate
    }
```

---

## 🗂️ Schema Table Details & Constraints

### 1. `Customers`
* **Purpose**: Manages subscriber identity and account status.
* **Constraints & Integrity**:
  * `PhoneNumber` is guaranteed unique (`UQ_Customers_PhoneNumber`) to prevent duplicate enrollments.
  * `Status` is protected by a domain `CHECK` constraint restricting entries to only `Active` or `Suspended` states.

### 2. `Plans`
* **Purpose**: Catalog of available network data and voice bundles.
* **Constraints & Integrity**:
  * `Price` uses a `CHECK` constraint to prevent negative billing amounts (`Price >= 0.00`).
  * `DataGB` enforces non-negative data allotments (`DataGB >= 0`).

### 3. `Subscriptions`
* **Purpose**: Junction table linking customers to their chosen plans.
* **Constraints & Integrity**:
  * Foreign Key referential integrity to both `Customers` and `Plans`.
  * `ON DELETE CASCADE` is set on the `Customers` dependency to automatically clean up subscriptions upon customer deletion.
  * Defaults the subscription start to the system date/time (`GETDATE()`).

### 4. `Call_Records` (CDR Telemetry)
* **Purpose**: High-throughput storage of calls (expecting millions/billions of records).
* **Enterprise Scaling Optimizations**:
  * Primary Key (`CallID`) utilizes a **`BIGINT`** data type to prevent ID overflow at scale.
  * Indexing strategies: Optimized with custom B-Tree non-clustered indexes on `SenderNumber`, `ReceiverNumber`, and `CallDate` using a `FILLFACTOR = 90` to balance read speed and page split overhead during batch inserts.

### 5. `Mobile_Money`
* **Purpose**: Handles peer-to-peer financial transactions within the network.
* **Enterprise Scaling & Integrity**:
  * `TxID` is backed by **`BIGINT`** to scale with high transaction volumes.
  * `Amount` is strictly verified to prevent negative transfers (`Amount >= 0.00`).
  * Enforces `CHECK` constraint to prevent self-transfers (`SenderID <> ReceiverID`).
  * Formatted using `DECIMAL(18,2)` to meet banking standards for currency.

---

## ⚡ Indexing & Performance Design

To ensure sub-second query response times under high concurrency and huge volumes, the schema applies targeted indexing:

| Table | Index Name | Column(s) | Index Type | Target Optimization |
| :--- | :--- | :--- | :--- | :--- |
| **Call_Records** | `IX_CallRecords_SenderNumber` | `SenderNumber` | Non-Clustered | Outbound caller history queries |
| **Call_Records** | `IX_CallRecords_ReceiverNumber` | `ReceiverNumber` | Non-Clustered | Inbound caller history queries |
| **Call_Records** | `IX_CallRecords_CallDate` | `CallDate` | Non-Clustered | Time-series billing & analytics |
| **Subscriptions** | `IX_Subscriptions_CustomerID` | `CustomerID` | Non-Clustered | Customer active-plan joins |
| **Subscriptions** | `IX_Subscriptions_PlanID` | `PlanID` | Non-Clustered | Plan popularity analytics |
| **Mobile_Money** | `IX_MobileMoney_SenderID` | `SenderID` | Non-Clustered | Outgoing money transfers |
| **Mobile_Money** | `IX_MobileMoney_ReceiverID` | `ReceiverID` | Non-Clustered | Incoming money transfers |
| **Mobile_Money** | `IX_MobileMoney_TxDate` | `TxDate` | Non-Clustered | Ledger audit & reconciliation |

---

## 🚀 Setup & Execution Guide

### Prerequisites
* **Microsoft SQL Server 2016** or newer.
* **SQL Server Management Studio (SSMS)** or Azure Data Studio.

### Installation Instructions
1. Clone or download this repository.
2. Open SQL Server Management Studio (SSMS) and connect to your SQL Server instance.
3. Open the file **`telecom_db_schema.sql`** in SSMS (`Ctrl + O`).
4. Click **Execute** (`F5`) or press the Run button.

The script is safe to rerun; it leverages standard `IF NOT EXISTS` checks to ensure the database, tables, indexes, and constraints are configured cleanly without destroying existing configurations.

### 🧪 Sample Data & Verification
The script automatically seeds a testing suite of data upon creation. You can run the following test queries to verify relationship integrity:

```sql
USE TelecomDB;
GO

-- 1. Verify Active Subscriptions
SELECT 
    c.FullName, 
    c.PhoneNumber, 
    p.PlanName, 
    p.Price, 
    s.ActivationDate 
FROM dbo.Customers c
JOIN dbo.Subscriptions s ON c.CustomerID = s.CustomerID
JOIN dbo.Plans p ON s.PlanID = p.PlanID;

-- 2. Verify Call Records (CDR)
SELECT * FROM dbo.Call_Records ORDER BY CallDate DESC;

-- 3. Verify Mobile Money Transfers
SELECT 
    snd.FullName AS Sender, 
    rcv.FullName AS Receiver, 
    m.Amount, 
    m.TxDate 
FROM dbo.Mobile_Money m
JOIN dbo.Customers snd ON m.SenderID = snd.CustomerID
JOIN dbo.Customers rcv ON m.ReceiverID = rcv.CustomerID;
```

---

## 🛡️ License

This project is open-source and available under the [MIT License](LICENSE).
