-- QA Dashboard Database
CREATE DATABASE QADashboard;
GO
USE QADashboard;
GO

CREATE TABLE Users (
    Id INT IDENTITY(1,1) PRIMARY KEY,
    Username NVARCHAR(50) NOT NULL UNIQUE,
    Password NVARCHAR(100) NOT NULL,
    Role NVARCHAR(20) DEFAULT 'user',
    IsApproved BIT DEFAULT 0,
    CreatedDate DATETIME DEFAULT GETDATE()
);

CREATE TABLE DashboardData (
    Id INT IDENTITY(1,1) PRIMARY KEY,
    Section NVARCHAR(50) NOT NULL,
    DataJson NVARCHAR(MAX),
    UpdatedBy NVARCHAR(50),
    UpdatedDate DATETIME DEFAULT GETDATE()
);

INSERT INTO Users (Username, Password, Role, IsApproved) 
VALUES ('019081', '019081', 'admin', 1);

PRINT 'Database ready';
