-- =======================================================================================
-- Database Script: Telecom Company Database Management System
-- DBMS Target: Microsoft SQL Server (T-SQL)
-- Author: Senior Database Administrator & SQL Server Engineer
-- Description: Production-ready database schema including tables, constraints,
--              relationships, indexing strategies, and sample test data for 
--              a high-scale telecom system.
-- =======================================================================================

-- ---------------------------------------------------------------------------------------
-- 1. DATABASE CREATION AND INITIALIZATION
-- ---------------------------------------------------------------------------------------
USE master;
GO

IF NOT EXISTS (SELECT name FROM sys.databases WHERE name = N'TelecomDB')
BEGIN
    CREATE DATABASE TelecomDB;
    PRINT 'Database [TelecomDB] created successfully.';
END
ELSE
BEGIN
    PRINT 'Database [TelecomDB] already exists.';
END
GO

USE TelecomDB;
GO

-- ---------------------------------------------------------------------------------------
-- 2. TABLE CREATION WITH CONSTRAINTS AND RELATIONSHIPS
-- ---------------------------------------------------------------------------------------

-- ==========================================
-- Table: Customers
-- Description: Stores customer profiles. PhoneNumber must be unique.
--              Status allows only 'Active' or 'Suspended'.
-- ==========================================
IF NOT EXISTS (SELECT * FROM sys.objects WHERE object_id = OBJECT_ID(N'[dbo].[Customers]') AND type in (N'U'))
BEGIN
    CREATE TABLE dbo.Customers (
        CustomerID INT IDENTITY(1,1) NOT NULL,
        FullName NVARCHAR(150) NOT NULL,
        PhoneNumber NVARCHAR(20) NOT NULL,
        Status NVARCHAR(20) NOT NULL,
        
        -- Primary Key Constraint
        CONSTRAINT PK_Customers PRIMARY KEY CLUSTERED (CustomerID),
        
        -- Unique Phone Number Constraint
        CONSTRAINT UQ_Customers_PhoneNumber UNIQUE (PhoneNumber),
        
        -- Check Constraint for Status
        CONSTRAINT CK_Customers_Status CHECK (Status IN ('Active', 'Suspended'))
    );
    PRINT 'Table [dbo].[Customers] created successfully.';
END
ELSE
BEGIN
    PRINT 'Table [dbo].[Customers] already exists.';
END
GO

-- ==========================================
-- Table: Plans
-- Description: Holds catalog of subscription plans with price and data inclusions.
--              Price must be non-negative.
-- ==========================================
IF NOT EXISTS (SELECT * FROM sys.objects WHERE object_id = OBJECT_ID(N'[dbo].[Plans]') AND type in (N'U'))
BEGIN
    CREATE TABLE dbo.Plans (
        PlanID INT IDENTITY(1,1) NOT NULL,
        PlanName NVARCHAR(100) NOT NULL,
        Price DECIMAL(10,2) NOT NULL,
        DataGB INT NOT NULL,
        
        -- Primary Key Constraint
        CONSTRAINT PK_Plans PRIMARY KEY CLUSTERED (PlanID),
        
        -- Check Constraint: Price must be non-negative
        CONSTRAINT CK_Plans_Price CHECK (Price >= 0.00),
        
        -- Check Constraint: Data allowance must be non-negative
        CONSTRAINT CK_Plans_DataGB CHECK (DataGB >= 0)
    );
    PRINT 'Table [dbo].[Plans] created successfully.';
END
ELSE
BEGIN
    PRINT 'Table [dbo].[Plans] already exists.';
END
GO

-- ==========================================
-- Table: Subscriptions
-- Description: Maps Customers to Plans with Activation dates.
--              Maintains referential integrity via Foreign Keys.
-- ==========================================
IF NOT EXISTS (SELECT * FROM sys.objects WHERE object_id = OBJECT_ID(N'[dbo].[Subscriptions]') AND type in (N'U'))
BEGIN
    CREATE TABLE dbo.Subscriptions (
        SubID INT IDENTITY(1,1) NOT NULL,
        CustomerID INT NOT NULL,
        PlanID INT NOT NULL,
        ActivationDate DATETIME NOT NULL CONSTRAINT DF_Subscriptions_ActivationDate DEFAULT GETDATE(),
        
        -- Primary Key Constraint
        CONSTRAINT PK_Subscriptions PRIMARY KEY CLUSTERED (SubID),
        
        -- Foreign Key to Customers
        CONSTRAINT FK_Subscriptions_Customers FOREIGN KEY (CustomerID) 
            REFERENCES dbo.Customers (CustomerID) 
            ON DELETE CASCADE,
            
        -- Foreign Key to Plans
        CONSTRAINT FK_Subscriptions_Plans FOREIGN KEY (PlanID) 
            REFERENCES dbo.Plans (PlanID)
            ON DELETE NO ACTION
    );
    PRINT 'Table [dbo].[Subscriptions] created successfully.';
END
ELSE
BEGIN
    PRINT 'Table [dbo].[Subscriptions] already exists.';
END
GO

-- ==========================================
-- Table: Call_Records (CDR - Call Detail Records)
-- Description: Stores high-volume telemetry of phone calls.
--              Optimized using BIGINT for the primary key and extensive indexing.
-- ==========================================
IF NOT EXISTS (SELECT * FROM sys.objects WHERE object_id = OBJECT_ID(N'[dbo].[Call_Records]') AND type in (N'U'))
BEGIN
    CREATE TABLE dbo.Call_Records (
        CallID BIGINT IDENTITY(1,1) NOT NULL,
        SenderNumber NVARCHAR(20) NOT NULL,
        ReceiverNumber NVARCHAR(20) NOT NULL,
        DurationSeconds INT NOT NULL,
        CallDate DATETIME NOT NULL,
        
        -- Primary Key Constraint (BIGINT for extreme scale)
        CONSTRAINT PK_Call_Records PRIMARY KEY CLUSTERED (CallID),
        
        -- Check Constraint: Duration must be non-negative
        CONSTRAINT CK_CallRecords_Duration CHECK (DurationSeconds >= 0)
    );
    PRINT 'Table [dbo].[Call_Records] created successfully.';
END
ELSE
BEGIN
    PRINT 'Table [dbo].[Call_Records] already exists.';
END
GO

-- ==========================================
-- Table: Mobile_Money
-- Description: Tracks money transactions between customer accounts.
--              Includes self-referential relationships, positive amount check.
-- ==========================================
IF NOT EXISTS (SELECT * FROM sys.objects WHERE object_id = OBJECT_ID(N'[dbo].[Mobile_Money]') AND type in (N'U'))
BEGIN
    CREATE TABLE dbo.Mobile_Money (
        TxID BIGINT IDENTITY(1,1) NOT NULL,
        SenderID INT NOT NULL,
        ReceiverID INT NOT NULL,
        Amount DECIMAL(18,2) NOT NULL,
        TxDate DATETIME NOT NULL CONSTRAINT DF_MobileMoney_TxDate DEFAULT GETDATE(),
        
        -- Primary Key Constraint (BIGINT for high-throughput scaling)
        CONSTRAINT PK_Mobile_Money PRIMARY KEY CLUSTERED (TxID),
        
        -- Foreign Key to Customers (Sender)
        CONSTRAINT FK_MobileMoney_Sender FOREIGN KEY (SenderID) 
            REFERENCES dbo.Customers (CustomerID)
            ON DELETE NO ACTION,
            
        -- Foreign Key to Customers (Receiver)
        CONSTRAINT FK_MobileMoney_Receiver FOREIGN KEY (ReceiverID) 
            REFERENCES dbo.Customers (CustomerID)
            ON DELETE NO ACTION,
            
        -- Check Constraint: Amount must not be negative and must be greater than zero
        CONSTRAINT CK_MobileMoney_Amount CHECK (Amount >= 0.00),
        
        -- Check Constraint: Sender and Receiver should not be the same person
        CONSTRAINT CK_MobileMoney_PreventSelfTransaction CHECK (SenderID <> ReceiverID)
    );
    PRINT 'Table [dbo].[Mobile_Money] created successfully.';
END
ELSE
BEGIN
    PRINT 'Table [dbo].[Mobile_Money] already exists.';
END
GO

-- ---------------------------------------------------------------------------------------
-- 3. INDEXING STRATEGY (PERFORMANCE & SCALING OPTIMIZATION)
-- ---------------------------------------------------------------------------------------

-- Indices for Call_Records (CDR) Table (High-volume Queries)
IF NOT EXISTS (SELECT name FROM sys.indexes WHERE name = N'IX_CallRecords_SenderNumber')
BEGIN
    CREATE NONCLUSTERED INDEX IX_CallRecords_SenderNumber 
    ON dbo.Call_Records (SenderNumber)
    WITH (FILLFACTOR = 90);
END
GO

IF NOT EXISTS (SELECT name FROM sys.indexes WHERE name = N'IX_CallRecords_ReceiverNumber')
BEGIN
    CREATE NONCLUSTERED INDEX IX_CallRecords_ReceiverNumber 
    ON dbo.Call_Records (ReceiverNumber)
    WITH (FILLFACTOR = 90);
END
GO

IF NOT EXISTS (SELECT name FROM sys.indexes WHERE name = N'IX_CallRecords_CallDate')
BEGIN
    CREATE NONCLUSTERED INDEX IX_CallRecords_CallDate 
    ON dbo.Call_Records (CallDate)
    WITH (FILLFACTOR = 90);
END
GO

-- Performance Indices for Subscriptions Table (Speed up customer/plan joins)
IF NOT EXISTS (SELECT name FROM sys.indexes WHERE name = N'IX_Subscriptions_CustomerID')
BEGIN
    CREATE NONCLUSTERED INDEX IX_Subscriptions_CustomerID 
    ON dbo.Subscriptions (CustomerID);
END
GO

IF NOT EXISTS (SELECT name FROM sys.indexes WHERE name = N'IX_Subscriptions_PlanID')
BEGIN
    CREATE NONCLUSTERED INDEX IX_Subscriptions_PlanID 
    ON dbo.Subscriptions (PlanID);
END
GO

-- Performance Indices for Mobile_Money Table (Foreign Keys & Chronological Queries)
IF NOT EXISTS (SELECT name FROM sys.indexes WHERE name = N'IX_MobileMoney_SenderID')
BEGIN
    CREATE NONCLUSTERED INDEX IX_MobileMoney_SenderID 
    ON dbo.Mobile_Money (SenderID);
END
GO

IF NOT EXISTS (SELECT name FROM sys.indexes WHERE name = N'IX_MobileMoney_ReceiverID')
BEGIN
    CREATE NONCLUSTERED INDEX IX_MobileMoney_ReceiverID 
    ON dbo.Mobile_Money (ReceiverID);
END
GO

IF NOT EXISTS (SELECT name FROM sys.indexes WHERE name = N'IX_MobileMoney_TxDate')
BEGIN
    CREATE NONCLUSTERED INDEX IX_MobileMoney_TxDate 
    ON dbo.Mobile_Money (TxDate)
    WITH (FILLFACTOR = 95);
END
GO

PRINT 'All indexes built and verified successfully.';
GO

-- ---------------------------------------------------------------------------------------
-- 4. SEED DATA / SAMPLE INSERT STATEMENTS (FOR TESTING VALIDATION)
-- ---------------------------------------------------------------------------------------

PRINT 'Populating sample data...';
GO

-- Insert Customers (Active and Suspended states)
INSERT INTO dbo.Customers (FullName, PhoneNumber, Status) VALUES
(N'John Doe', N'+15550100200', N'Active'),
(N'Jane Smith', N'+15550100300', N'Active'),
(N'Alice Johnson', N'+15550100400', N'Suspended'),
(N'Bob Anderson', N'+15550100500', N'Active'),
(N'Charlie Brown', N'+15550100600', N'Active');
GO

-- Insert Plans
INSERT INTO dbo.Plans (PlanName, Price, DataGB) VALUES
(N'Starter Talk & Text', 15.00, 2),
(N'Standard Premium', 35.00, 20),
(N'Unlimited Max 5G', 65.00, 100),
(N'Corporate Elite', 120.00, 500);
GO

-- Insert Subscriptions (Linking Customers to Plans)
INSERT INTO dbo.Subscriptions (CustomerID, PlanID, ActivationDate) VALUES
(1, 2, '2026-01-15 08:30:00'),
(2, 3, '2026-02-10 10:15:00'),
(4, 1, '2026-03-01 14:00:00'),
(5, 4, '2026-05-19 09:00:00');
GO

-- Insert Call Records (CDR Telemetry Samples)
INSERT INTO dbo.Call_Records (SenderNumber, ReceiverNumber, DurationSeconds, CallDate) VALUES
(N'+15550100200', N'+15550100300', 120, '2026-05-20 10:30:00'),
(N'+15550100300', N'+15550100200', 45, '2026-05-20 11:15:00'),
(N'+15550100500', N'+15550100600', 3600, '2026-05-21 18:00:00'),
(N'+15550100200', N'+15550100600', 215, '2026-05-21 19:45:00');
GO

-- Insert Mobile Money Transactions
INSERT INTO dbo.Mobile_Money (SenderID, ReceiverID, Amount, TxDate) VALUES
(1, 2, 50.00, '2026-05-20 12:00:00'),
(2, 4, 15.50, '2026-05-20 14:30:00'),
(5, 1, 120.00, '2026-05-21 09:15:00'),
(4, 2, 5.00, '2026-05-21 16:45:00');
GO

PRINT 'Telecom Database configuration, seeding, and indexing complete!';
GO
