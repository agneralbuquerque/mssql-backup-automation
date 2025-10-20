# Changelog

All notable changes to MSSQL Backup Automation will be documented in this file.

The format is based on [Keep a Changelog](https://keepachangelog.com/en/1.0.0/),
and this project adheres to [Semantic Versioning](https://semver.org/spec/v2.0.0.html).

## [2.0.0] - 2025-01-20

### Added
- Complete script refactoring with improved structure
- Comprehensive README with SEO optimization
- Test connection script (`test_connection_mssql.ps1`)
- Detailed troubleshooting section
- Security best practices documentation
- Configuration examples
- Monitoring integration guide

### Changed
- Reorganized all configuration variables to the top of the script
- Improved error handling and logging
- Enhanced email notification format
- Better Zabbix integration

### Fixed
- File permission checks
- Log directory creation
- Network path handling
- Email encoding issues

## [1.0.0] - 2024-XX-XX

### Added
- Initial release
- Full database backup functionality
- RESTORE VERIFYONLY integrity checks
- 7-Zip compression with encryption
- Email notifications
- Zabbix monitoring support
- Automatic cleanup (7/30 days retention)
- Comprehensive logging
- Network storage support
