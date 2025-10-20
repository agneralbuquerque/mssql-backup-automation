# 🔵 MSSQL Backup Automation

[![License: MIT](https://img.shields.io/badge/License-MIT-yellow.svg)](https://opensource.org/licenses/MIT)
[![PowerShell](https://img.shields.io/badge/PowerShell-5.1%2B-blue.svg)](https://docs.microsoft.com/en-us/powershell/)
[![SQL Server](https://img.shields.io/badge/SQL%20Server-2012%2B-red.svg)](https://www.microsoft.com/sql-server)
[![Maintenance](https://img.shields.io/badge/Maintained%3F-yes-green.svg)](https://github.com/agneralbuquerque/mssql-backup-automation/graphs/commit-activity)

> **Production-ready automated backup solution for Microsoft SQL Server with integrity verification, compression, and Zabbix monitoring**

Enterprise-grade PowerShell script for automating SQL Server database backups with built-in integrity checks, 7-Zip compression, email notifications, and Zabbix monitoring integration.

---

## ✨ Features

- ✅ **Full Database Backups** - Complete backup of SQL Server databases
- ✅ **Integrity Verification** - Automatic `RESTORE VERIFYONLY` checks
- ✅ **7-Zip Compression** - Encrypted compression with password protection
- ✅ **Email Notifications** - Detailed backup reports via SMTP
- ✅ **Zabbix Monitoring** - Built-in integration for monitoring systems
- ✅ **Network Storage Support** - Copy backups to network paths
- ✅ **Automatic Cleanup** - Configurable retention policies (7/30 days)
- ✅ **Comprehensive Logging** - Detailed logs with timestamps
- ✅ **Multiple Databases** - Backup multiple databases in one run
- ✅ **Error Handling** - Robust error detection and reporting

---

## 📋 Requirements

### System Requirements
- **OS:** Windows Server 2012 or later
- **SQL Server:** 2012 or later (Express, Standard, Enterprise)
- **PowerShell:** 5.1 or later
- **Disk Space:** Sufficient for backups + compressed archives

### Software Dependencies
- **SQL Server PowerShell Module** (`SqlServer`)
- **7-Zip** (for compression and encryption)
- **SMTP Server** (for email notifications - optional)
- **Zabbix Agent** (for monitoring - optional)

---

## 🚀 Quick Start

### 1. Clone the Repository

```powershell
git clone https://github.com/agneralbuquerque/mssql-backup-automation.git
cd mssql-backup-automation
```

### 2. Install Dependencies

```powershell
# Install SQL Server PowerShell module
Install-Module -Name SqlServer -Force -AllowClobber

# Install 7-Zip (via Chocolatey)
choco install 7zip -y

# Or download manually from: https://www.7-zip.org/
```

### 3. Configure the Script

Edit `backup_mssql.ps1` and update the configuration variables at the top:

```powershell
# ============================================================================
# CONFIGURATION SECTION - EDIT THESE VARIABLES
# ============================================================================

# SQL Server Configuration
$ServerName = 'YOUR_SQL_SERVER_INSTANCE'  # e.g., 'localhost' or 'SERVER\INSTANCE'
$DatabaseNames = @("Database1", "Database2", "Database3")
$SQLUsername = "sa"  # SQL Server authentication username
$SQLPassword = "YourStrongPassword"  # SQL Server authentication password

# Backup Configuration
$BackupDirectory = "C:\Backups\MSSQL"  # Local backup directory
$DestinationPath2 = "D:\Backups\MSSQL"  # Secondary local path
$NetworkBackupPath = "\\SERVER\Backups\MSSQL"  # Network path (optional)

# 7-Zip Configuration
$7ZipPassword = "YourEncryptionPassword"  # Strong password for encryption

# Email Configuration
$EmailFrom = "backup@yourdomain.com"
$EmailTo = "admin@yourdomain.com"
$SMTPServer = "smtp.gmail.com"
$SMTPPort = 587
$SMTPUsername = "your-email@gmail.com"
$SMTPPassword = "your-app-password"

# Zabbix Configuration (optional)
$ZabbixServer = "zabbix.yourdomain.com"
$ZabbixHost = "sql-server-01"
$ZabbixKey = "backup.mssql.status"
```

### 4. Test the Script

```powershell
# Run manually first to test
.\backup_mssql.ps1

# Check the log file
Get-Content "C:\Backups\MSSQL\backup_log.txt" -Tail 50
```

### 5. Schedule with Task Scheduler

```powershell
# Create a scheduled task (run as Administrator)
$Action = New-ScheduledTaskAction -Execute "PowerShell.exe" `
    -Argument "-ExecutionPolicy Bypass -File C:\Scripts\backup_mssql.ps1"

$Trigger = New-ScheduledTaskTrigger -Daily -At "02:00AM"

$Principal = New-ScheduledTaskPrincipal -UserId "SYSTEM" `
    -LogonType ServiceAccount -RunLevel Highest

Register-ScheduledTask -TaskName "SQL Server Backup" `
    -Action $Action -Trigger $Trigger -Principal $Principal `
    -Description "Automated SQL Server database backup"
```

---

## 📖 How It Works

### Backup Process Flow

```
1. Initialize Logging
   ↓
2. For Each Database:
   ├─ Create .bak file
   ├─ Verify integrity (RESTORE VERIFYONLY)
   └─ Delete old backups (>7 days)
   ↓
3. Compress all .bak files
   ├─ Create encrypted 7z archive
   └─ Delete original .bak files
   ↓
4. Copy to Destinations
   ├─ Local secondary path
   └─ Network path
   ↓
5. Send Notifications
   ├─ Email report
   └─ Update Zabbix
   ↓
6. Cleanup
   └─ Delete old archives (>30 days)
```

### Backup File Naming

```
Database_DD.MM.YYYY_HHhMMm.bak
backup_DD.MM.YYYY_HHhMMm.7z
```

**Example:**
```
MyDatabase_20.01.2025_02h00m.bak
backup_20.01.2025_02h00m.7z
```

---

## ⚙️ Configuration Options

### Retention Policies

```powershell
# Delete .bak files older than 7 days
Get-ChildItem -Path $BackupDirectory -Filter "*.bak" | 
    Where-Object { $_.LastWriteTime -lt (Get-Date).AddDays(-7) } | 
    Remove-Item -Force

# Delete .7z archives older than 30 days
Get-ChildItem -Path $BackupDirectory -Filter "*.7z" | 
    Where-Object { $_.LastWriteTime -lt (Get-Date).AddDays(-30) } | 
    Remove-Item -Force
```

### Email Notifications

The script sends detailed email reports including:
- Backup start/end times
- Total duration
- Databases backed up
- Compression ratio
- File sizes
- Destination paths
- Any errors encountered

### Zabbix Integration

Send backup status to Zabbix:

```powershell
# Success: 1, Failure: 0
zabbix_sender -z $ZabbixServer -s $ZabbixHost -k $ZabbixKey -o 1
```

---

## 🔐 Security Best Practices

### 1. Credentials Management

**❌ Don't:**
```powershell
$SQLPassword = "password123"  # Hardcoded password
```

**✅ Do:**
```powershell
# Use Windows Authentication when possible
$SQLUsername = $null
$SQLPassword = $null

# Or use encrypted credentials
$SecurePassword = ConvertTo-SecureString "password" -AsPlainText -Force
$Credential = New-Object System.Management.Automation.PSCredential($SQLUsername, $SecurePassword)
```

### 2. File Permissions

```powershell
# Restrict access to the script
$Acl = Get-Acl "C:\Scripts\backup_mssql.ps1"
$Acl.SetAccessRuleProtection($true, $false)
$Rule = New-Object System.Security.AccessControl.FileSystemAccessRule(
    "BUILTIN\Administrators", "FullControl", "Allow"
)
$Acl.AddAccessRule($Rule)
Set-Acl "C:\Scripts\backup_mssql.ps1" $Acl
```

### 3. Encryption

Always use strong passwords for 7-Zip encryption:

```powershell
# ❌ Weak
$7ZipPassword = "123456"

# ✅ Strong
$7ZipPassword = "Xy9#mK2$pL8@qR5&nT3!"
```

### 4. Network Security

```powershell
# Use secure network paths with proper authentication
$NetworkBackupPath = "\\SERVER\Backups\MSSQL"

# Ensure the service account has write permissions
# Use domain accounts, not local accounts
```

---

## 🧪 Testing & Validation

### Test Connection

Use the included `test_connection_mssql.ps1` script:

```powershell
.\test_connection_mssql.ps1
```

This will verify:
- SQL Server connectivity
- Authentication
- Database access
- Backup directory permissions
- 7-Zip installation

### Test Backup Restoration

```powershell
# Extract the backup
& "C:\Program Files\7-Zip\7z.exe" x "backup_20.01.2025_02h00m.7z" -p"YourPassword"

# Restore to a test database
RESTORE DATABASE TestDB 
FROM DISK = 'C:\Backups\MSSQL\MyDatabase_20.01.2025_02h00m.bak'
WITH MOVE 'MyDatabase' TO 'C:\SQLData\TestDB.mdf',
     MOVE 'MyDatabase_log' TO 'C:\SQLData\TestDB_log.ldf',
     REPLACE
```

---

## 📊 Monitoring

### Log File Analysis

```powershell
# View recent logs
Get-Content "C:\Backups\MSSQL\backup_log.txt" -Tail 100

# Search for errors
Select-String -Path "C:\Backups\MSSQL\backup_log.txt" -Pattern "ERROR"

# Check backup success
Select-String -Path "C:\Backups\MSSQL\backup_log.txt" -Pattern "Backup concluído com sucesso"
```

### Zabbix Monitoring

Create a Zabbix item:

```
Name: SQL Server Backup Status
Type: Zabbix trapper
Key: backup.mssql.status
Type of information: Numeric (unsigned)
Value mapping: 0=Failed, 1=Success
```

Create triggers:

```
Name: SQL Server Backup Failed
Expression: {host:backup.mssql.status.last()}=0
Severity: High
```

---

## 🐛 Troubleshooting

### Common Issues

#### 1. "Cannot connect to SQL Server"

**Solution:**
```powershell
# Check SQL Server service
Get-Service -Name MSSQLSERVER

# Test connection
Test-NetConnection -ComputerName localhost -Port 1433

# Verify authentication
sqlcmd -S localhost -U sa -P YourPassword -Q "SELECT @@VERSION"
```

#### 2. "Access denied to backup directory"

**Solution:**
```powershell
# Grant permissions to SQL Server service account
$Acl = Get-Acl "C:\Backups\MSSQL"
$Rule = New-Object System.Security.AccessControl.FileSystemAccessRule(
    "NT SERVICE\MSSQLSERVER", "FullControl", "ContainerInherit,ObjectInherit", "None", "Allow"
)
$Acl.AddAccessRule($Rule)
Set-Acl "C:\Backups\MSSQL" $Acl
```

#### 3. "7-Zip not found"

**Solution:**
```powershell
# Install 7-Zip
choco install 7zip -y

# Or verify installation
Test-Path "C:\Program Files\7-Zip\7z.exe"
```

#### 4. "Email notification failed"

**Solution:**
```powershell
# Test SMTP connection
Test-NetConnection -ComputerName smtp.gmail.com -Port 587

# For Gmail, use App Password:
# https://myaccount.google.com/apppasswords
```

---

## 📚 Additional Resources

### Related Repositories

- **[Database Backup Suite](https://github.com/agneralbuquerque/database-backup-suite)** - Main hub
- **[MySQL Backup Automation](https://github.com/agneralbuquerque/mysql-backup-automation)**
- **[PostgreSQL Backup Automation](https://github.com/agneralbuquerque/postgresql-backup-automation)**
- **[Proxmox Backup Automation](https://github.com/agneralbuquerque/proxmox-backup-automation)**

### Documentation

- [SQL Server Backup Overview](https://docs.microsoft.com/en-us/sql/relational-databases/backup-restore/backup-overview-sql-server)
- [PowerShell SqlServer Module](https://docs.microsoft.com/en-us/powershell/module/sqlserver/)
- [7-Zip Command Line](https://sevenzip.osdn.jp/chm/cmdline/index.htm)

---

## 🤝 Contributing

Contributions are welcome! Please read our [Contributing Guide](CONTRIBUTING.md) first.

### How to Contribute

1. Fork the repository
2. Create a feature branch (`git checkout -b feature/AmazingFeature`)
3. Commit your changes (`git commit -m 'Add some AmazingFeature'`)
4. Push to the branch (`git push origin feature/AmazingFeature`)
5. Open a Pull Request

---

## 📝 License

This project is licensed under the MIT License - see the [LICENSE](LICENSE) file for details.

---

## 🌟 Support

If you find this project helpful:

- ⭐ Star the repository
- 🐛 Report bugs
- 💡 Suggest features
- 📖 Improve documentation
- 🤝 Contribute code

---

## 📞 Contact

**Agner Albuquerque**

- GitHub: [@agneralbuquerque](https://github.com/agneralbuquerque)
- Email: agner@pinguiminformatica.com.br

---

## 🏆 Acknowledgments

- Microsoft SQL Server Team
- PowerShell Community
- 7-Zip Project
- Zabbix Community

---

<div align="center">

**Made with ❤️ by [Agner Albuquerque](https://github.com/agneralbuquerque)**

[⬆ Back to Top](#-mssql-backup-automation)

</div>
