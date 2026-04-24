use UzBank_Pro
--Shu steplar bilan bajarsangiz boladi. Ozingiz xohlagan approach bilan ham ishlasangiz boladi. 

--Baholash sizlarni technical and soft skills tomondan boladi. 
--Technical da sizlar har bir qismini qanday qilganingiz, 
--proyekt nima haqida bolgani, umumiy process, 
--qilgan ishlaringizni step by step tushuntirib berasiz. 
--Soft skills qismi uchun sizlar presentation tuzib kelishlaringiz kerak, 
--presentation da sizlar qanday muammo bolgani, 
--bu muammoni yechish uchun bizga qanday yol kerak bolgani, 
--bu yechim uchun SQL qanday yordam bergani va bu kompaniya/proyekt 
--uchun qanday maqsadlar qoyilsa keyingi qismlarda kompaniya daromadini oshirish mumkinligi 
--va oldingi muammolarni oldini olish mumkinligi haqida bolishi kerak.




--------------------------------------------------------------------------------
select * from  Customers  --done	  [ 10 000  ] - Customers
select * from  Branches   --done	  [ 5       ] - Branches
select * from  Employees  --done	  [ 50      ] - Employees
select * from  Accounts	  --done	  [ 10 000  ] - Accounts
select * from  Loans	  --done	  [ 1500 	] - Loans

----------------------------KPI 1----------------------------------------------------------------------------------------------------------

  select 
      b.BranchName, 
      a.AccountType, 
      format(sum(a.Balance), 'N0') + ' UZS' as TotalBalance,
      count(a.AccountID) AS NumberOfAccounts
  from Accounts a
  join Branches b on a.BranchID = b.BranchID
  where a.Status <> 'Closed' 
  group by b.BranchName, a.AccountType
  order by a.AccountType, SUM(a.Balance) desc;

/**
	Above query tell us Branchvise account types and their total Balance by account types.
**/

 

-------------------------------KPI 2----------------------------------------------------------------

select AccountType,count(AccountType) as AccountType_Count,sum(Balance) as TotalBalance
from Accounts
group by AccountType

/**
Counts total balance per account type, and suggest account holders to invest their savings
**/


-------------------------------KPI 3 -------------------------------------------------------------
	           	--COUNT OF CUSTOMERS BY BRANCH AND EMPLOYEE COUNT BY BRANCH--

select 
    b.BranchID,
    b.BranchName,
    b.City,
    count(distinct a.CustomerID) as Total_Customers,
    count(distinct e.EmployeeID) as Total_Employees
from Branches b
left join Accounts a 
 on b.BranchID = a.BranchID
left join Employees e 
 on b.BranchID = e.BranchID
group by b.BranchID, b.BranchName, b.City
order by Total_Customers desc;


------------------------------------KPI 4 -------------------------------------------------------------

;with cte_Total_Balance as ( select  BranchID, 
                                     sum(Balance) as Branch_Total_Balance
							 from    Accounts
							 group by BranchID
							 ),


	cte_Total_Employees	 as ( select BranchID,
	                                 count(EmployeeID) as Total_Employees
							  from Employees
							  group by BranchID
							  )

select b.BranchName,
	   format(a.Branch_Total_Balance,'C', 'uz-UZ') as Branch_Total_Balance,
	   e.Total_Employees
from Branches b
left join cte_Total_Balance a
on b.BranchID=a.BranchID
left join cte_Total_Employees e  
on b.BranchID=e.BranchID
order by Branch_Total_Balance desc;



/**
	It calculates Total balance per branch where accounts are active, Calculates total count of employees which helps 
	to distribute manpower or increase salarie, adding  incentives to salaries.
**/
------------------------------------KPI 5-----------------------------------------------------------------------------------------------------
				--I want to know which branch is releasing most loans

select b.BranchName, format(sum(l.Amount), 'N0') as Total_Loan_Per_Branch
from Branches b
join Accounts a
on b.BranchID=a.BranchID
join Loans l
on a.CustomerID=l.CustomerID
where l.Status='Active' and	a.Status='Active'
/**
  where l.Status='Paid'   and	a.Status='Active'                                 <- Calculates Loans which has been closed already
  
  where l.Status='Active' and	a.Status='Active' and l.StartDate like '2026%'	  <- Calculates total loans released,  and filters By Loan Released Dates
**/
group by b.BranchName
order by Total_Loan_Per_Branch; 
------------------------------------------------------------------------------------------------------------------------------------------


/**Get ready…
•	Top 3 Customers with the Highest Total Balance Across All Accounts 
•	Customers Who Have More Than One Active Loan
•	Transactions That Were Flagged as Fraudulent                                                                                                 
•	Total Loan Amount Issued Per Branch
•	Customers who made multiple large transactions (above $10,000) within a short time frame (less than 1 hour apart)
•	Customers who have made transactions from different countries within 10 minutes, a common red flag for fraud.
Now ask yourself why you have typed that much query.
 **/
------------------------------------------------------------------------------------------------------------------------------------------
			 --Top 3 Customers with the Highest Total Balance Across All Accounts

;with cte_customerwealth as ( select 
                                      customerid, 
                                      sum(balance) as total_balance 
                               from accounts
                               group by customerid )


select top 3 c.fullname, 
             format(w.total_balance, 'c', 'UZ-UZ') as total_balance
from cte_customerwealth w
join customers c 
on w.customerid = c.customerid
order by w.total_balance desc; 
------------------------------------------------------------------------------------------------------------------------------------------
        -- •	Customers Who Have More Than One Active Loan

select 
    c.customerid, 
    c.fullname, 
    count(l.loanid) as active_loan_count, 
    format(sum(l.amount), 'c', 'UZ-UZ') as total_borrowed_amount
from customers c
join loans l on c.customerid = l.customerid
where l.status = 'active' 
group by c.customerid, c.fullname
having count(l.loanid) > 1 
order by active_loan_count desc;



------------------------------------------------------------------------------------------------------------------------------------------
           --•	Transactions That Were Flagged as Fraudulent 
select * from Transactions where Status='Failed';


------------------------------------------------------------------------------------------------------------------------------------------
 		   --•	Total Loan Amount Issued Per Branch


select 
    b.branchname, 
    b.city, 
    count(distinct l.loanid) as total_loans_issued, 
    format(sum(l.amount), 'c', 'UZ-UZ') as total_loan_volume
from branches b
join accounts a 
 on b.branchid = a.branchid

join customers c 
 on a.customerid = c.customerid
join loans l on c.customerid = l.customerid
where l.Status='Active'
group by b.branchname, b.city
order by sum(l.amount) desc;

SELECT * FROM Loans
------------------------------------------------------------------------------------------------------------------------------------------
---•	Customers who made multiple large transactions (above $1000) within a short time frame (less than 1 hour apart)

-- Defining "Large" as 127,000,000 UZS (~$1000)
DECLARE @LargeAmount DECIMAL(18,2) = 12700000; 

SELECT DISTINCT
    c.FullName,
    a.AccountID,
    T1.TransactionID AS First_TXN_ID,
    T1.Amount AS First_Amount,
    T2.TransactionID AS Second_TXN_ID,
    T2.Amount AS Second_Amount,
    T1.TransactionDate AS Second_Time,
    T2.TransactionDate AS First_Time,
    DATEDIFF(MINUTE, T2.TransactionDate, T1.TransactionDate) AS Minutes_Apart
FROM Transactions T1
JOIN Transactions T2 ON T1.AccountID = T2.AccountID 
    AND T1.TransactionID < T2.TransactionID -- Avoid matching a transaction with itself
JOIN Accounts a ON T1.AccountID = a.AccountID
JOIN Customers c ON a.CustomerID = c.CustomerID
WHERE T1.Amount >= @LargeAmount 
  AND T2.Amount >= @LargeAmount
  AND ABS(DATEDIFF(MINUTE, T1.TransactionDate, T2.TransactionDate)) <= 60 -- Within 1 hour
ORDER BY First_Time DESC;
------------------------------------------------------------------------------------------------------------------------------------------
--•	Customers who have made transactions from different countries within 10 minutes, a common red flag for fraud.
SELECT 
    c.FullName,
    a.AccountID,
    T1.Location AS Location_A,
    T1.TransactionDate AS Time_A,
    T2.Location AS Location_B,
    T2.TransactionDate AS Time_B,
    DATEDIFF(MINUTE, T1.TransactionDate, T2.TransactionDate) AS Time_Difference_Minutes
FROM Transactions T1
JOIN Transactions T2 ON T1.AccountID = T2.AccountID 
    AND T1.TransactionID < T2.TransactionID -- Avoid matching row with itself
JOIN Accounts a ON T1.AccountID = a.AccountID
JOIN Customers c ON a.CustomerID = c.CustomerID
WHERE T1.Location <> T2.Location -- Must be different countries
  AND ABS(DATEDIFF(MINUTE, T1.TransactionDate, T2.TransactionDate)) <= 10 -- Within 10 minutes
ORDER BY T1.TransactionDate DESC;



















































-----------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------
												   --Table Creation Part


 CREATE DATABASE UzBank_Pro;

USE UzBank_Pro;

-- 1. Branches: Every account and employee needs a location.
CREATE TABLE Branches (
    BranchID INT PRIMARY KEY IDENTITY(1,1),
    BranchName NVARCHAR(100) NOT NULL,
    City NVARCHAR(50),
    Address NVARCHAR(255),
    ManagerID INT NULL -- Will link to Employees later
);

USE UzBank_Pro;

select * from Branches
ALTER TABLE Branches 
ADD State NVARCHAR(50),
    ContactNumber NVARCHAR(20);



USE UzBank_Pro;


UPDATE Branches
SET 
   
    State = CASE 
        WHEN BranchName LIKE '%Toshkent%' THEN 'Tashkent Region'
        WHEN BranchName LIKE '%Samarqand%' THEN 'Samarkand Region'
        WHEN BranchName LIKE '%Buxoro%' THEN 'Bukhara Region'
        WHEN BranchName LIKE '%Namangan%' THEN 'Namangan Region'
        ELSE 'Xiva Region' 
    END,
    ContactNumber = '+998 71 ' + CAST(1000000 + ABS(CHECKSUM(NEWID()) % 8999999) AS VARCHAR);


-- 2. Customers: The core "People" of the bank.
CREATE TABLE Customers (
    CustomerID INT PRIMARY KEY IDENTITY(1,1),
    FullName NVARCHAR(100) NOT NULL,
    DOB DATE,
    Email NVARCHAR(100) UNIQUE,
    PhoneNumber NVARCHAR(20),
    NationalID NVARCHAR(20) UNIQUE, -- PINFL
    EmploymentStatus NVARCHAR(50),
    AnnualIncome DECIMAL(18,2),
    CreatedAt DATETIME DEFAULT GETDATE()
);

-- 1. Add the Address column
ALTER TABLE Customers
ADD [Address] NVARCHAR(255);


-- 1. Add the TaxID column (Fixed length 9 for UZ standard)
ALTER TABLE Customers
ADD TaxID CHAR(9);


USE UzBank_Pro;


-- If the column exists, we skip this. If not, we add it.
IF NOT EXISTS (SELECT * FROM sys.columns WHERE object_id = OBJECT_ID('Customers') AND name = 'TaxID')
BEGIN
    ALTER TABLE Customers ADD TaxID CHAR(9);
END


-- 3. Departments: Organizational structure for HR.
CREATE TABLE Departments (
    DepartmentID INT PRIMARY KEY IDENTITY(1,1),
    DepartmentName NVARCHAR(100) NOT NULL
);


-- 4. Employees: Links to Branch and Department.
CREATE TABLE Employees (
    EmployeeID INT PRIMARY KEY IDENTITY(1,1),
    BranchID INT FOREIGN KEY REFERENCES Branches(BranchID),
    DepartmentID INT FOREIGN KEY REFERENCES Departments(DepartmentID),
    FullName NVARCHAR(100) NOT NULL,
    Position NVARCHAR(50),
    Salary DECIMAL(18,2),
    HireDate DATE,
    Status NVARCHAR(20) DEFAULT 'Active'
);

-- 5. Accounts: Links to Customer and Branch.
CREATE TABLE Accounts (
    AccountID INT PRIMARY KEY IDENTITY(1,1),
    CustomerID INT FOREIGN KEY REFERENCES Customers(CustomerID),
    BranchID INT FOREIGN KEY REFERENCES Branches(BranchID),
    AccountType NVARCHAR(50), -- Salary, Business, Savings
    Balance DECIMAL(18,2) DEFAULT 0,
    Currency NVARCHAR(10) DEFAULT 'UZS',
    Status NVARCHAR(20) DEFAULT 'Active',
    CreatedAt DATETIME DEFAULT GETDATE()
);

-- 6. Loans: Links to Customer.
CREATE TABLE Loans (
    LoanID INT PRIMARY KEY IDENTITY(1,1),
    CustomerID INT FOREIGN KEY REFERENCES Customers(CustomerID),
    LoanType NVARCHAR(50),
    Amount DECIMAL(18,2),
    InterestRate DECIMAL(5,2),
    StartDate DATE,
    Status NVARCHAR(20) DEFAULT 'Active'
);


-- 7. CreditCards: Links to Customer.

CREATE TABLE CreditCards (
    CardID INT PRIMARY KEY IDENTITY(1,1),
    CustomerID INT FOREIGN KEY REFERENCES Customers(CustomerID),
    CardNumber CHAR(16) UNIQUE,
    CardType NVARCHAR(20), -- UzCard, Humo, Visa
    CVV CHAR(3),
    ExpiryDate DATE,
    [Limit] DECIMAL(18,2),
    [Status] NVARCHAR(20) DEFAULT 'Active'
);


-- 8. OnlineBankingUsers: Links to Customer.
CREATE TABLE OnlineBankingUsers (
    UserID INT PRIMARY KEY IDENTITY(1,1),
    CustomerID INT FOREIGN KEY REFERENCES Customers(CustomerID),
    Username NVARCHAR(50) UNIQUE,
    PasswordHash NVARCHAR(255),
    LastLogin DATETIME
);



-- 9. Transactions: Links to Accounts.
CREATE TABLE Transactions (
    TransactionID INT PRIMARY KEY IDENTITY(1,1),
    AccountID INT FOREIGN KEY REFERENCES Accounts(AccountID),
    TransactionType NVARCHAR(50), -- Deposit, Withdrawal, Transfer
    Amount DECIMAL(18,2),
    TransactionDate DATETIME DEFAULT GETDATE()
);


ALTER TABLE Transactions 
ADD Currency CHAR(3) DEFAULT 'UZS',
    Status NVARCHAR(20) DEFAULT 'Completed',
    ReferenceNo NVARCHAR(100);
GO
UPDATE Transactions SET Currency = 'UZS' WHERE Currency IS NULL;

-- 1. Add the Location column if missing
IF NOT EXISTS (SELECT * FROM sys.columns WHERE object_id = OBJECT_ID('Transactions') AND name = 'Location')
    ALTER TABLE Transactions ADD Location NVARCHAR(50) DEFAULT 'Uzbekistan';
GO
-- 10. FraudDetection: Links to Customers and Transactions.
CREATE TABLE FraudDetection (
    FraudID INT PRIMARY KEY IDENTITY(1,1),
    CustomerID INT FOREIGN KEY REFERENCES Customers(CustomerID),
    TransactionID INT, -- Manual Ref
    RiskLevel NVARCHAR(20), -- Low, Medium, High
    ReportedDate DATETIME DEFAULT GETDATE()
);



-- 11. KYC (Know Your Customer)
CREATE TABLE KYC (KYCID INT PRIMARY KEY IDENTITY, CustomerID INT FOREIGN KEY REFERENCES Customers(CustomerID), DocumentType NVARCHAR(50), DocumentNumber NVARCHAR(50), VerificationDate DATETIME DEFAULT GETDATE());

-- 12. MobileBankingTransactions
CREATE TABLE MobileBankingTransactions (MBID INT PRIMARY KEY IDENTITY, AccountID INT FOREIGN KEY REFERENCES Accounts(AccountID), DeviceID NVARCHAR(100), Location NVARCHAR(100), Amount DECIMAL(18,2));

-- 13. Merchants (Stores using the bank)
CREATE TABLE Merchants (MerchantID INT PRIMARY KEY IDENTITY, BusinessName NVARCHAR(100), Category NVARCHAR(50), BranchID INT FOREIGN KEY REFERENCES Branches(BranchID));

-- 14. MerchantTransactions (POS/Terminal)
CREATE TABLE MerchantTransactions (MTID INT PRIMARY KEY IDENTITY, MerchantID INT FOREIGN KEY REFERENCES Merchants(MerchantID), AccountID INT FOREIGN KEY REFERENCES Accounts(AccountID), Amount DECIMAL(18,2), TransDate DATETIME DEFAULT GETDATE());

-- 15. BillPayments (Utilities/Gas)
CREATE TABLE BillPayments (BillID INT PRIMARY KEY IDENTITY, AccountID INT FOREIGN KEY REFERENCES Accounts(AccountID), BillerName NVARCHAR(100), Amount DECIMAL(18,2), Status NVARCHAR(20));

-- 16. AML_Cases (Anti-Money Laundering)
CREATE TABLE AML_Cases (CaseID INT PRIMARY KEY IDENTITY, CustomerID INT FOREIGN KEY REFERENCES Customers(CustomerID), Status NVARCHAR(20), InvestigationDate DATETIME DEFAULT GETDATE());

-- 17. RegulatoryReports (Central Bank)
CREATE TABLE RegulatoryReports (ReportID INT PRIMARY KEY IDENTITY, BranchID INT FOREIGN KEY REFERENCES Branches(BranchID), ReportType NVARCHAR(50), SubmissionDate DATETIME);

-- 18. CreditScores
CREATE TABLE CreditScores (ScoreID INT PRIMARY KEY IDENTITY, CustomerID INT FOREIGN KEY REFERENCES Customers(CustomerID), Score INT, LastUpdated DATETIME);

-- 19. UserAccessLogs (Security)
CREATE TABLE UserAccessLogs (LogID INT PRIMARY KEY IDENTITY, UserID INT FOREIGN KEY REFERENCES OnlineBankingUsers(UserID), IPAddress NVARCHAR(50), AccessTime DATETIME DEFAULT GETDATE());

-- 20. CyberSecurityIncidents
CREATE TABLE CyberSecurityIncidents (IncidentID INT PRIMARY KEY IDENTITY, Severity NVARCHAR(20), Description NVARCHAR(MAX), ReportedAt DATETIME DEFAULT GETDATE());


-- 21. Salaries (Employee Payroll)
CREATE TABLE Salaries (SalaryID INT PRIMARY KEY IDENTITY, EmployeeID INT FOREIGN KEY REFERENCES Employees(EmployeeID), Amount DECIMAL(18,2), PaymentDate DATE);

-- 22. EmployeeAttendance
CREATE TABLE EmployeeAttendance (AtID INT PRIMARY KEY IDENTITY, EmployeeID INT FOREIGN KEY REFERENCES Employees(EmployeeID), ClockIn DATETIME, ClockOut DATETIME);

-- 23. Investments (Stocks/Bonds)
CREATE TABLE Investments (InvID INT PRIMARY KEY IDENTITY, CustomerID INT FOREIGN KEY REFERENCES Customers(CustomerID), AssetType NVARCHAR(50), Value DECIMAL(18,2));

-- 24. ForeignExchange (Currency)
CREATE TABLE ForeignExchange (FXID INT PRIMARY KEY IDENTITY, CustomerID INT FOREIGN KEY REFERENCES Customers(CustomerID), FromCurrency NVARCHAR(10), ToCurrency NVARCHAR(10), Rate DECIMAL(10,4));

-- 25. InsurancePolicies
CREATE TABLE InsurancePolicies (PolicyID INT PRIMARY KEY IDENTITY, CustomerID INT FOREIGN KEY REFERENCES Customers(CustomerID), PolicyType NVARCHAR(50), Premium DECIMAL(18,2));

-- 26. DebtCollection (Unpaid Loans)
CREATE TABLE DebtCollection (DebtID INT PRIMARY KEY IDENTITY, LoanID INT FOREIGN KEY REFERENCES Loans(LoanID), AgentName NVARCHAR(100), RecoveryAmount DECIMAL(18,2));

-- 27. Claims (Insurance/Fraud)
CREATE TABLE Claims (ClaimID INT PRIMARY KEY IDENTITY, CustomerID INT FOREIGN KEY REFERENCES Customers(CustomerID), ClaimAmount DECIMAL(18,2), Status NVARCHAR(20));

-- 28. AuditLogs (Internal Tracking)
CREATE TABLE AuditLogs (AuditID INT PRIMARY KEY IDENTITY, TableName NVARCHAR(50), Operation NVARCHAR(20), ChangedBy NVARCHAR(50), ChangeDate DATETIME DEFAULT GETDATE());

-- 29. CustomerSupportTickets
CREATE TABLE CustomerSupportTickets (TicketID INT PRIMARY KEY IDENTITY, CustomerID INT FOREIGN KEY REFERENCES Customers(CustomerID), Subject NVARCHAR(255), Status NVARCHAR(20));

-- 30. StockTradingAccounts
CREATE TABLE StockTradingAccounts (StockID INT PRIMARY KEY IDENTITY, CustomerID INT FOREIGN KEY REFERENCES Customers(CustomerID), PortfolioValue DECIMAL(18,2), BrokerageTier NVARCHAR(20));

                                    
								                --TABLE COUNT--	
									SELECT COUNT(*) AS TableCount FROM sys.tables;
                                /** THIS STAGE, I HAVE COMPLETED AL 30 TABLE CREATION **/



---------------------------------------------------------------------------------------------------------------------------------------------
					                   	--Data Inserting Part--
					   
USE UzBank_Pro




/**To ensure you don't hit any **Foreign Key Constraint** errors during your 10,000-row insert, 
you must follow the "Gravity Flow": **Parents first, then Children, then Grandchildren.**

Here is the exact insertion order for all 30 tables:

### 🟢 Level 1: Foundation (The "Parents")
*No dependencies. Insert these first.*
1.  **Branches** (Must exist for Employees and Accounts)
2.  **Customers** (Must exist for almost everything)
3.  **Departments** (Must exist for Employees)
4.  **CyberSecurityIncidents** (Independent logs)
5.  **AuditLogs** (Independent tracking)

---

### 🟡 Level 2: Core Entities (The "Children")
*Requires Level 1 IDs to exist.*
6.  **Employees** (Needs BranchID, DepartmentID)
7.  **Accounts** (Needs CustomerID, BranchID)
8.  **Loans** (Needs CustomerID)
9.  **Merchants** (Needs BranchID)
10. **KYC** (Needs CustomerID)
11. **OnlineBankingUsers** (Needs CustomerID)
12. **CreditCards** (Needs CustomerID)
13. **Investments** (Needs CustomerID)
14. **InsurancePolicies** (Needs CustomerID)
15. **CreditScores** (Needs CustomerID)
16. **StockTradingAccounts** (Needs CustomerID)
17. **ForeignExchange** (Needs CustomerID)
18. **AML_Cases** (Needs CustomerID)
19. **CustomerSupportTickets** (Needs CustomerID)

---

### 🟠 Level 3: Activities & Transactions (The "Grandchildren")
*Requires Level 2 IDs to exist.*
20. **Transactions** (Needs AccountID)
21. **MobileBankingTransactions** (Needs AccountID)
22. **BillPayments** (Needs AccountID)
23. **MerchantTransactions** (Needs MerchantID, AccountID)
24. **LoanPayments** (Needs LoanID)
25. **DebtCollection** (Needs LoanID)
26. **Salaries** (Needs EmployeeID)
27. **EmployeeAttendance** (Needs EmployeeID)
28. **UserAccessLogs** (Needs UserID)
29. **FraudDetection** (Needs CustomerID and TransactionID)
30. **Claims** (Needs CustomerID)

---

### 🚀 Pro-Tip for your Presentation:
Explain to Sherzodbek that this hierarchy represents **Data Normalization**. 
* **Why?** To prevent data redundancy (e.g., we don't store a customer's name in the `Transactions` table, only their `AccountID`). 
* **Result:** The database is faster, smaller, and less prone to errors.

**Should I provide the 10,000-row "Master Script" for the Level 1 and Level 2 tables now?**

**/


-- Insert 5 Major Uzbekistan Branches into your existing table
INSERT INTO Branches (BranchName, City, Address)
VALUES 
('Toshkent Markaziy', 'Toshkent', 'Amir Temur ko''chasi, 15-uy'),
('Samarqand Silk Road', 'Samarqand', 'Registon maydoni, 2-uy'),
('Buxoro Qadimiy', 'Buxoro', 'Baxouddin Naqshband ko''chasi, 10-uy'),
('Namangan Sanoat', 'Namangan', 'Istiqlol ko''chasi, 5-uy'),
('Xiva Ichan Qala', 'Xiva', 'Pahlavon Mahmud ko''chasi, 1-uy');






-- 1. Update Branches by picking the FIRST 'Branch Director' found for that Branch
UPDATE b
SET b.ManagerID = e.EmployeeID
FROM Branches b
JOIN Employees e ON b.BranchID = e.BranchID
WHERE e.Position = 'Branch Director';
GO

-- 2. Verification: Let's see who is running each city
SELECT 
    b.BranchName, 
    e.FullName AS ManagerName, 
    e.Position,
    e.HireDate
FROM Branches b
LEFT JOIN Employees e ON b.ManagerID = e.EmployeeID;
GO


				--------------------------------------------

							--CUSTOMERS--



--;WITH FirstNames AS (
--    SELECT id, name FROM (VALUES (0,'Alisher'),(1,'Sardor'),(2,'Javohir'),(3,'Dilshod'),(4,'Temur'),(5,'Farhod'),(6,'Otabek'),(7,'Bekzod'),(8,'Madina'),(9,'Nigora')) AS F(id, name)
--),
--LastNames AS (
--    SELECT id, surname FROM (VALUES (0,'Karimov'),(1,'Abduvaliyev'),(2,'Tursunov'),(3,'Umarov'),(4,'Ismoilov'),(5,'Rahmonov'),(6,'Sodiqov'),(7,'Azimov')) AS L(id, surname)
--),
--NewData AS (
--    SELECT 
--        c.CustomerID,
--        f.name + ' ' + l.surname AS NewName,
--        LOWER(f.name + l.surname) + CAST(c.CustomerID AS VARCHAR) + '@mail.uz' AS NewEmail
--    FROM Customers c
--    JOIN FirstNames f ON f.id = (c.CustomerID % 10)
--    JOIN LastNames l ON l.id = (c.CustomerID % 8)
--)
--UPDATE c
--SET 
--    c.FullName = nd.NewName,
--    c.Email = nd.NewEmail
--FROM Customers c
--JOIN NewData nd ON c.CustomerID = nd.CustomerID;
--GO

-- 3. Verify the fix
select FullName,count(FullName) from Customers
group by FullName

select EmploymentStatus,count(EmploymentStatus) from Customers
group by EmploymentStatus



-- 2. Update Addresses based on the Branch City
-- We use a CTE to find the "Primary Branch" for each customer
;WITH CustomerBranchCity AS (
    SELECT DISTINCT
        c.CustomerID,
        b.City AS CityName
    FROM Customers c
    JOIN Accounts a ON c.CustomerID = a.CustomerID
    JOIN Branches b ON a.BranchID = b.BranchID
)
UPDATE c
SET c.[Address] = 
    CASE 
        WHEN cbc.CityName = 'Tashkent'  THEN 'Amir Temur Street, House ' + CAST((ABS(CHECKSUM(NEWID())) % 150) + 1 AS VARCHAR)
        WHEN cbc.CityName = 'Samarkand' THEN 'Registan Square Road, Apt ' + CAST((ABS(CHECKSUM(NEWID())) % 80) + 1 AS VARCHAR)
        WHEN cbc.CityName = 'Bukhara'   THEN 'Bahauddin Naqshband St, Block ' + CAST((ABS(CHECKSUM(NEWID())) % 40) + 1 AS VARCHAR)
        WHEN cbc.CityName = 'Fergana'   THEN 'Al-Farghani Promenade, House ' + CAST((ABS(CHECKSUM(NEWID())) % 120) + 1 AS VARCHAR)
        WHEN cbc.CityName = 'Andijan'   THEN 'Bobur Avenue, Apt ' + CAST((ABS(CHECKSUM(NEWID())) % 95) + 1 AS VARCHAR)
        ELSE 'Main District Road, No. ' + CAST((ABS(CHECKSUM(NEWID())) % 200) + 1 AS VARCHAR)
    END + ', ' + cbc.CityName
FROM Customers c
JOIN CustomerBranchCity cbc ON c.CustomerID = cbc.CustomerID;
GO

-- 📊 Verification: Check Address Alignment
SELECT TOP 10 
    c.FullName, 
    b.BranchName, 
    b.City AS BranchCity, 
    c.[Address] AS CustomerAddress
FROM Customers c
JOIN Accounts a ON c.CustomerID = a.CustomerID
JOIN Branches b ON a.BranchID = b.BranchID;
GO


-- We use a CTE to generate a 9-digit sequence starting from 100,000,001
;WITH UniqueTaxGen AS (
    SELECT 
        CustomerID,
        CAST(100000000 + ROW_NUMBER() OVER (ORDER BY CustomerID) AS CHAR(9)) as NewTaxID
    FROM Customers
)
UPDATE c
SET c.TaxID = utg.NewTaxID
FROM Customers c
JOIN UniqueTaxGen utg ON c.CustomerID = utg.CustomerID;
GO
 ----------------------------------------------------------------------------------------------------------
							  --departments--

-- Insert Core Banking Departments
INSERT INTO Departments (DepartmentName)
VALUES 
('Retail Banking'),
('Corporate Finance'),
('IT & Digital Transformation'),
('Risk Management & Compliance'),
('Human Resources'),
('Credit & Underwriting');

-- Verification
SELECT * FROM Departments;
-----------------------------------------------------------------------------------------------------------------------
							--Employees--

-- 1. Create a CTE to generate fresh, unique data for your 50 rows
;WITH NewStaffData AS (
    SELECT 
        EmployeeID,
        -- Shuffled Names
        CASE (EmployeeID % 5) 
            WHEN 0 THEN 'Javohir ' WHEN 1 THEN 'Nigora ' WHEN 2 THEN 'Otabek ' WHEN 3 THEN 'Madina ' ELSE 'Sardor ' END + 
        CASE (EmployeeID % 4) 
            WHEN 0 THEN 'Karimov' WHEN 1 THEN 'Rahmonova' WHEN 2 THEN 'Sodiqov' ELSE 'Abduvaliyeva' END AS NewName,
        -- Fixed Hierarchy Distribution
        CASE 
            WHEN EmployeeID <= 5 THEN 'Branch Director'
            WHEN EmployeeID <= 15 THEN 'Department Manager'
            WHEN EmployeeID % 7 = 0 THEN 'Data Analyst'
            WHEN EmployeeID % 6 = 0 THEN 'Accountant'
            WHEN EmployeeID % 4 = 0 THEN 'Loan Specialist'
            WHEN EmployeeID % 3 = 0 THEN 'IT Support'
            WHEN EmployeeID % 2 = 0 THEN 'Cashier'
            ELSE 'Customer Relationship Manager'
        END AS NewPosition
    FROM Employees
)
-- 2. Apply the new data to the existing table
UPDATE e
SET 
    e.FullName = n.NewName,
    e.Position = n.NewPosition,
    -- Calculate Salary based on the NEW position
    e.Salary = CASE 
        WHEN n.NewPosition = 'Branch Director' THEN 22000000 + (ABS(CHECKSUM(e.EmployeeID)) % 5000000)
        WHEN n.NewPosition = 'Department Manager' THEN 14000000 + (ABS(CHECKSUM(e.EmployeeID)) % 3000000)
        WHEN n.NewPosition IN ('Data Analyst', 'Accountant', 'Loan Specialist') THEN 9500000 + (ABS(CHECKSUM(e.EmployeeID)) % 4000000)
        ELSE 6000000 + (ABS(CHECKSUM(e.EmployeeID)) % 3000000)
    END
FROM Employees e
JOIN NewStaffData n ON e.EmployeeID = n.EmployeeID;
GO

-- 3. Final Check: Diversity and Hierarchy
SELECT TOP 10 FullName, Position, Salary 
FROM Employees 
ORDER BY Salary DESC;
------------------------------------------------------------------------------------------------------

select * from Accounts 
select * from Customers ;


-- 1. Clear any previous attempts to avoid duplicates


-- 2. Insert 10,000 Accounts with Age Validation
INSERT INTO Accounts (CustomerID, BranchID, AccountType, Balance, Currency, Status, CreatedAt)
SELECT 
    c.CustomerID,
    (c.CustomerID % 5) + 1 AS BranchID,
    -- 50/30/20 Distribution
    CASE 
        WHEN c.CustomerID % 10 < 5 THEN 'Salary'     
        WHEN c.CustomerID % 10 < 8 THEN 'Business'   
        ELSE 'Savings'                               
    END AS AccountType,
    -- Realistic Balances
    CASE 
        WHEN c.CustomerID % 10 < 5 THEN (ABS(CHECKSUM(NEWID())) % 8000000) + 1000000
        WHEN c.CustomerID % 10 < 8 THEN (ABS(CHECKSUM(NEWID())) % 100000000) + 10000000
        ELSE (ABS(CHECKSUM(NEWID())) % 40000000) + 5000000
    END AS Balance,
    'UZS' AS Currency,
    'Active' AS Status,
    -- LOGIC: Ensure account was opened AFTER they turned 18
    -- We take their DOB, add 18 years, and then add a random number of days (0-500)
    DATEADD(DAY, (ABS(CHECKSUM(NEWID())) % 500), DATEADD(YEAR, 18, c.DOB)) AS CreatedAt
FROM Customers c;
GO

-- 3. Validation Query: Check if anyone is "Underage" at Account Opening
SELECT 
    COUNT(*) AS IllegalAccounts 
FROM Accounts a
JOIN Customers c ON a.CustomerID = c.CustomerID
WHERE a.CreatedAt < DATEADD(YEAR, 18, c.DOB);

USE UzBank_Pro;
GO

UPDATE Accounts
SET Status = 
    CASE 
        WHEN AccountID % 20 = 0 THEN 'Closed'    -- 5% (Customers who left)
        WHEN AccountID % 10 = 0 THEN 'Blocked'   -- 5% (Security/Fraud issues)
        WHEN AccountID % 15 = 0 THEN 'Inactive'  -- ~7% (No activity)
        ELSE 'Active'                            -- 83% (Normal users)
    END;
GO

-- 📊 Let's see the breakdown
SELECT 
    Status, 
    COUNT(*) AS TotalCount,
    CAST(COUNT(*) * 100.0 / 10000 AS DECIMAL(5,2)) AS [Percentage %]
FROM Accounts
GROUP BY Status;

--------------------------------------------------------------------------------------------------------------
						  --Transactions--


-- 2. Inject some "Impossible Travel" data for testing
-- We pick 5 random customers and give them two transactions in different countries 5 mins apart
INSERT INTO Transactions (AccountID, TransactionType, Amount, Currency, TransactionDate, Status, ReferenceNo, Location)
VALUES 
(1, 'Withdrawal', 500000, 'UZS', GETDATE(), 'Completed', 'TRVL-OK-1', 'Uzbekistan'),
(1, 'Withdrawal', 200000, 'UZS', DATEADD(MINUTE, 5, GETDATE()), 'Completed', 'TRVL-FRAUD-1', 'USA'),
(5, 'Transfer', 1000000, 'UZS', GETDATE(), 'Completed', 'TRVL-OK-2', 'Uzbekistan'),
(5, 'Transfer', 1500000, 'UZS', DATEADD(MINUTE, 8, GETDATE()), 'Completed', 'TRVL-FRAUD-2', 'UAE');
GO

-- 2. Generate exactly 10 transactions per account (10,000 accounts * 10 = 100,000 rows)
;WITH RowGenerator AS (
    SELECT 1 AS n
    UNION ALL
    SELECT n + 1 FROM RowGenerator WHERE n < 10
)
INSERT INTO Transactions (AccountID, TransactionType, Amount, TransactionDate)
SELECT 
    a.AccountID,
    -- Transaction Type Distribution
    CASE (ABS(CHECKSUM(NEWID())) % 10)
        WHEN 0 THEN 'Transfer' 
        WHEN 1 THEN 'Withdrawal' 
        WHEN 2 THEN 'Withdrawal' -- More withdrawals for realism
        ELSE 'Deposit'           -- Most transactions are deposits to maintain balance
    END AS TransactionType,
    -- Amount Logic: Scaled by Account Type
    CASE 
        WHEN a.AccountType = 'Business' THEN (ABS(CHECKSUM(NEWID())) % 20000000) + 1000000 -- 1M - 21M
        WHEN a.AccountType = 'Salary' THEN (ABS(CHECKSUM(NEWID())) % 3000000) + 50000      -- 50k - 3M
        ELSE (ABS(CHECKSUM(NEWID())) % 8000000) + 200000                                 -- 200k - 8.2M
    END AS Amount,
    -- COMPLIANCE: Date must be AFTER Account Opening (CreatedAt)
    -- We add random minutes/hours to the Account opening date
    DATEADD(MINUTE, (ABS(CHECKSUM(NEWID())) % 525600), a.CreatedAt) AS TransactionDate -- Spread over ~1 year
FROM Accounts a
CROSS JOIN RowGenerator
-- Optional: Only allow transactions for Active/Inactive/Blocked accounts
-- (Closed accounts usually have their history, but we can keep it simple)
WHERE a.Status <> 'Closed' 
OPTION (MAXRECURSION 0);
GO

-- 📊 Verification: Check the scale and status alignment
SELECT 
    COUNT(*) AS [Total Transactions],
    FORMAT(SUM(Amount), 'N0') + ' UZS' AS [Total Cash Flow],
    (SELECT COUNT(DISTINCT AccountID) FROM Transactions) AS [Accounts with History]

FROM Transactions;







-- 1. Create a temporary selection of 20,000 rows to change to 'Payment'
-- We target Withdrawals and Transfers to keep your Deposits (Income) high.
;WITH RandomRows AS (
    SELECT TOP (20000) TransactionType, Amount
    FROM Transactions
    WHERE TransactionType IN ('Withdrawal', 'Transfer')
    ORDER BY NEWID() -- This picks them randomly across all 10,000 accounts
)
UPDATE RandomRows
SET TransactionType = 'Payment';
GO

-- 2. Adjust Amounts for 'Payment' (Payments via Payme/Click are usually smaller)
-- This makes the data look like real phone/utility bills (5,000 to 150,000 UZS)
UPDATE Transactions
SET Amount = (ABS(CHECKSUM(NEWID())) % 145000) + 5000 
WHERE TransactionType = 'Payment' 
  AND AccountID IN (SELECT AccountID FROM Accounts WHERE AccountType = 'Salary');
GO






								  --update 

-- 1. Use a CTE to calculate the Average for each Account
-- 2. Update status to 'Failed' if Amount > (Avg * 5)
;WITH AccountAverages AS (
    SELECT 
        AccountID, 
        AVG(Amount) as AvgAmount
    FROM Transactions
    GROUP BY AccountID
)
UPDATE t
SET t.Status = 'Failed',
    t.ReferenceNo = 'FLAGGED-ANOMALY-' + RIGHT(t.ReferenceNo, 8) -- Mark the RefNo for the Audit
FROM Transactions t
JOIN AccountAverages aa ON t.AccountID = aa.AccountID
WHERE t.Amount > (aa.AvgAmount * 5)  -- Threshold: 5 times the usual amount
  AND t.Status = 'Completed';        -- Only flag previously successful ones
GO

-- 📊 Verification: Show the "Fraudulent" Anomalies






USE UzBank_Pro;
GO

-- Reset all transactions to 'Completed' (unless the account itself is blocked)
USE UzBank_Pro;
GO

-- 1. Sync the Transactions table first
UPDATE Transactions
SET ReferenceNo = 'FLAGGED-ANOMALY-' + CAST(TransactionID AS VARCHAR)
WHERE Status = 'Failed';

-- 2. Cleanup: Ensure 'Completed' transactions don't have 'FLAGGED' tags
UPDATE Transactions
SET ReferenceNo = 'TXN-OK-' + CAST(TransactionID + 100000 AS VARCHAR)
WHERE Status = 'Completed' AND ReferenceNo LIKE 'FLAGGED%';
GO
GO

-- Also flag any transaction from a Blocked account as a Fraud attempt
UPDATE t
SET t.ReferenceNo = 'ERR-BLOCK-ATTEMPT',
    t.Status = 'Failed'
FROM Transactions t
JOIN Accounts a ON t.AccountID = a.AccountID
WHERE a.Status = 'Blocked';
GO

-------------------------------------------------------------------------------------------------------
USE UzBank_Pro;
GO

UPDATE t
SET 
    t.Status = CASE 
                  WHEN a.Status = 'Blocked' THEN 'Failed' 
                  WHEN a.Status = 'Closed' THEN 'Failed' 
                  ELSE 'Completed' 
               END,
    t.ReferenceNo = CASE 
                       WHEN a.Status = 'Blocked' THEN 'ERR-BLOCK-' + CAST(a.AccountID AS VARCHAR)
                       WHEN a.Status = 'Closed' THEN 'ERR-CLOSE-' + CAST(a.AccountID AS VARCHAR)
                       ELSE 'TXN-OK-' + CAST(t.TransactionID + 100000 AS VARCHAR)
                    END
FROM Transactions t
JOIN Accounts a ON t.AccountID = a.AccountID
WHERE t.Status IS NULL; -- Only update rows that are currently empty
GO
-----------------------------------------------------------------------------------------------------------
							 
							 --LOANS---

-- 2. Insert Loans only for Salary and Business accounts
INSERT INTO Loans (CustomerID, LoanType, Amount, InterestRate, StartDate, Status)
SELECT TOP 1500
    a.CustomerID,
    -- Logical Loan Mapping
    CASE 
        WHEN a.AccountType = 'Business' THEN 'Business'
        WHEN a.CustomerID % 3 = 0 THEN 'Home'
        WHEN a.CustomerID % 3 = 1 THEN 'Auto'
        ELSE 'Personal'
    END AS LoanType,
    -- Amount: Business accounts get significantly more credit
    CASE 
        WHEN a.AccountType = 'Business' THEN (ABS(CHECKSUM(NEWID())) % 400000000) + 100000000 -- 100M - 500M
        ELSE (ABS(CHECKSUM(NEWID())) % 40000000) + 5000000                             -- 5M - 45M
    END AS Amount,
    -- Interest Rates: Business (16%), Others (22-26%)
    CASE 
        WHEN a.AccountType = 'Business' THEN 16.00
        WHEN a.CustomerID % 3 = 0 THEN 18.50 -- Home
        ELSE 24.00                           -- Auto/Personal
    END AS InterestRate,
    -- COMPLIANCE: Loan must start AFTER Account Creation
    DATEADD(DAY, (ABS(CHECKSUM(NEWID())) % 180) + 30, a.CreatedAt) AS StartDate,
    -- Status
    CASE 
        WHEN a.CustomerID % 30 = 0 THEN 'Defaulted'
        WHEN a.CustomerID % 15 = 0 THEN 'Paid'
        ELSE 'Active'
    END AS Status
FROM Accounts a
WHERE a.AccountType IN ('Salary', 'Business') -- <--- THE "SAVINGS" FILTER
  AND a.Status = 'Active'                     -- Only lend to Active customers
ORDER BY NEWID();
GO

-- 📊 Verification: Prove that no Savings accounts have loans
SELECT 
    A.AccountType, 
    COUNT(L.LoanID) AS LoanCount,
    FORMAT(SUM(L.Amount), 'N0') + ' UZS' AS TotalLent
FROM Accounts A
LEFT JOIN Loans L ON A.CustomerID = L.CustomerID
GROUP BY A.AccountType;

select * from Loans;



-- Add EndDate if you haven't already
IF NOT EXISTS (SELECT * FROM sys.columns WHERE object_id = OBJECT_ID('Loans') AND name = 'EndDate')
BEGIN
    ALTER TABLE Loans ADD EndDate DATE;
END






-- 1. Ensure the EndDate column exists (Safe Check)
IF NOT EXISTS (SELECT * FROM sys.columns WHERE object_id = OBJECT_ID('Loans') AND name = 'EndDate')
BEGIN
    ALTER TABLE Loans ADD EndDate DATE;
END
GO

-- 2. Update existing rows with your Logic
UPDATE Loans
SET 
    -- Update Types to match your instructions
    LoanType = CASE 
        WHEN CustomerID % 4 = 0 THEN 'Mortgage'
        WHEN CustomerID % 4 = 1 THEN 'Business'
        WHEN CustomerID % 4 = 2 THEN 'Auto'
        ELSE 'Personal'
    END,
    -- Set realistic Interest Rates
    InterestRate = CASE 
        WHEN CustomerID % 4 = 0 THEN 13.50 -- Mortgage
        WHEN CustomerID % 4 = 1 THEN 17.00 -- Business
        WHEN CustomerID % 4 = 2 THEN 22.00 -- Auto
        ELSE 26.50                        -- Personal
    END,
    -- Calculate EndDate based on the StartDate and Type
    EndDate = CASE 
        WHEN CustomerID % 4 = 0 THEN DATEADD(YEAR, 15, StartDate) -- 15 Years
        WHEN CustomerID % 4 = 1 THEN DATEADD(YEAR, 5, StartDate)  -- 5 Years
        WHEN CustomerID % 4 = 2 THEN DATEADD(YEAR, 3, StartDate)  -- 3 Years
        ELSE DATEADD(YEAR, 1, StartDate)                         -- 1 Year
    END;
GO

-- 3. Final Step: Synchronize the Status based on the Date (March 2026)
UPDATE Loans
SET Status = 
    CASE 
        WHEN EndDate < '2026-03-22' THEN 'Paid'   -- If it ended before today
        WHEN CustomerID % 50 = 0 THEN 'Defaulted' -- Keep a small % of bad debt
        ELSE 'Active'                             -- Still in progress
    END;
GO

-- 📊 Verification: Check the Date vs. Status logic
SELECT 
    Status, 
    LoanType, 
    COUNT(*) AS TotalCount,
    MIN(StartDate) AS EarliestStart,
    MAX(EndDate) AS LatestEnd
FROM Loans
GROUP BY Status, LoanType
ORDER BY Status;
----------------------------------------------------------------------------------------------------------------------------------------------------------------
						   --Credit Cards--

INSERT INTO CreditCards (CustomerID, CardNumber, CardType, CVV, ExpiryDate, [Limit], [Status])
SELECT TOP 7000
    c.CustomerID,
    -- Generate Real BIN prefixes: 8600, 9860, or 4000
    CASE 
        WHEN c.CustomerID % 5 IN (0, 1) THEN '8600' -- UzCard
        WHEN c.CustomerID % 5 IN (2, 3) THEN '9860' -- Humo
        ELSE '4000'                                 -- Visa
    END + CAST(100000000000 + ABS(CHECKSUM(NEWID())) % 899999999999 AS CHAR(12)) AS CardNumber,
    -- Map CardType based on Prefix
    CASE 
        WHEN c.CustomerID % 5 IN (0, 1) THEN 'UzCard'
        WHEN c.CustomerID % 5 IN (2, 3) THEN 'Humo'
        ELSE 'Visa'
    END AS CardType,
    -- Secure 3-digit CVV
    CAST(ABS(CHECKSUM(NEWID())) % 899 + 100 AS CHAR(3)) AS CVV,
    -- Expiry: 3 to 5 years in the future from today
    DATEADD(YEAR, (ABS(CHECKSUM(NEWID())) % 3) + 3, '2026-03-22') AS ExpiryDate,
    -- Limit Logic: Visa gets 50M+, Local cards get 5M-15M
    CASE 
        WHEN c.CustomerID % 5 = 4 THEN (ABS(CHECKSUM(NEWID())) % 50000000) + 50000000
        ELSE (ABS(CHECKSUM(NEWID())) % 10000000) + 5000000
    END AS [Limit],
    'Active' AS [Status]
FROM Customers c
JOIN Accounts a ON c.CustomerID = a.CustomerID
WHERE a.Status = 'Active' 
  AND a.AccountType IN ('Salary', 'Business')
ORDER BY NEWID(); -- Randomly distribute cards across the customer base
GO

-- 📊 Verification: Check our New Card Portfolio
SELECT 
    CardType, 
    COUNT(*) AS TotalIssued,
    FORMAT(AVG([Limit]), 'N0') + ' UZS' AS AverageLimit,
    MIN(ExpiryDate) AS SoonestExpiry
FROM CreditCards
GROUP BY CardType;
/**
Gemini said
That is actually a sign that your Business Logic is working perfectly!

The reason you have 6,667 cards instead of 10,000 is due to the "Safety Filters" we built into the WHERE clause of the insertion script. In a real bank, not every person who walks in gets a credit card.

🕵️ Why are 3,333 customers missing cards?
Based on the code we ran, a customer was disqualified from receiving a card if they fell into any of these three categories:
Account Status (The 85/10/5 Rule):
You have roughly 1,500 customers whose accounts are either Blocked or Closed.
The script specifically said: WHERE a.Status = 'Active'. We don't send credit cards to blocked users!
Account Type (Product Logic): 
The script filtered for a.AccountType IN ('Salary', 'Business').
Customers who only have a Savings account were excluded. In the banking world, "Savings" is for depositing, while "Credit Cards" are for spending/credit lines.
The "Top 7000" Limit:
In the SELECT statement, we used TOP 7000.
Since only about 8,500 customers are "Active," and some of those only have "Savings" accounts, the pool of eligible customers was already smaller than 10,000. The query simply exhausted all eligible candidates before reaching the 7,000 cap.
**/



SELECT 
    a.Status AS AccountStatus, 
    a.AccountType, 
    COUNT(c.CustomerID) AS CustomerCount,
    CASE 
        WHEN a.Status <> 'Active' THEN 'Denied: Inactive/Blocked'
        WHEN a.AccountType = 'Savings' THEN 'Denied: Savings Only'
        ELSE 'Eligible'
    END AS IssuanceNote
FROM Customers c
JOIN Accounts a ON c.CustomerID = a.CustomerID
LEFT JOIN CreditCards cc ON c.CustomerID = cc.CustomerID
WHERE cc.CardID IS NULL
GROUP BY a.Status, a.AccountType;

----------------------------------------------------------------------------------------------------------------------------------------------------------------
								--fraud detection
USE UzBank_Pro;
GO

-- Clear the old data
TRUNCATE TABLE FraudDetection;

-- Insert every single Failed transaction into the Fraud table
INSERT INTO FraudDetection (CustomerID, TransactionID, RiskLevel, ReportedDate)
SELECT 
    a.CustomerID,
    t.TransactionID,
    CASE 
        WHEN t.Amount > 5000000 THEN 'Critical' 
        ELSE 'High' 
    END AS RiskLevel,
    t.TransactionDate
FROM Transactions t
JOIN Accounts a ON t.AccountID = a.AccountID
WHERE t.Status = 'Failed';
GO

----------------------------------------------------------------------------------------------------------------------------------------------------------------

















