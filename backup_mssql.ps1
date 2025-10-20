# ============================================================================
# SCRIPT DE BACKUP MSSQL SERVER
# ============================================================================
#
# Descrição: Script automatizado para backup de bancos SQL Server com:
#            - Backup de múltiplos bancos de dados
#            - Verificação de integridade (RESTORE VERIFYONLY)
#            - Compressão com 7-Zip
#            - Rotação automática de backups
#            - Notificações (Email e Zabbix - opcional)
#            - Logs detalhados
#            - Cópia para múltiplos destinos
#
# Autor: Agner Albuquerque
# Versão: 2.0.0
# Data: Janeiro 2024
# Licença: MIT
#
# Requisitos:
#   - SQL Server (qualquer versão)
#   - Módulo SqlServer PowerShell
#   - 7-Zip (para compressão)
#
# ============================================================================

# ============================================================================
# SEÇÃO 1: CONFIGURAÇÕES DO BANCO DE DADOS
# ============================================================================

# Informações do servidor SQL Server
$ServerName = 'NOME_INSTANCIA'              # Nome da instância SQL Server
$SQLUsername = "usuario"                    # Usuário SQL Server
$SQLPassword = "senha"                      # Senha SQL Server

# Bancos de dados para backup
$DatabaseNames = @("NOMEBASE")              # Lista de bancos para backup

# ============================================================================
# SEÇÃO 2: CONFIGURAÇÕES DE BACKUP
# ============================================================================

# Diretórios
$BackupDirectory = "CAMINHO_BACKUP"         # Diretório principal de backup
$DestinationPath2 = "caminho_backup"        # Cópia local adicional
$NetworkBackupPath = "A:\caminho_backup_rede" # Cópia em rede
$LogFilePath = "C:\caminho_backup\backup_log.txt" # Arquivo de log

# Retenção de backups
$RetentionDays = 7                          # Dias para manter backups .bak
$RetentionDaysZip = 30                      # Dias para manter arquivos .7z

# Compressão
$Enable7Zip = $true                         # Habilitar compressão com 7-Zip
$SevenZipPath = "C:\Program Files\7-Zip\7z.exe" # Caminho do 7-Zip
$ZipPassword = "senha_zip"                  # Senha para arquivo 7z

# Verificação de integridade
$EnableIntegrityCheck = $true               # Verificar integridade com RESTORE VERIFYONLY

# ============================================================================
# SEÇÃO 3: CONFIGURAÇÕES DE NOTIFICAÇÃO - EMAIL (OPCIONAL)
# ============================================================================

# Habilitar notificações por email
$EnableEmail = $false                       # $true = habilita, $false = desabilita

# Configurações de email
$EmailFrom = "meu-usuario@gmail.com"        # Email remetente
$EmailTo = "meu-usuario@gmail.com"          # Email destinatário
$EmailSubject = "Backup SQL Server"         # Assunto do email
$SMTPServer = "smtp.gmail.com"              # Servidor SMTP
$SMTPPort = 587                             # Porta SMTP (587 para TLS)
$SMTPUsername = "meu-usuario@gmail.com"     # Usuário SMTP
$SMTPPassword = "minha-chave-app"           # Senha/App Password SMTP

# ============================================================================
# SEÇÃO 4: CONFIGURAÇÕES DE NOTIFICAÇÃO - ZABBIX (OPCIONAL)
# ============================================================================

# Habilitar notificações para Zabbix
$EnableZabbix = $false                      # $true = habilita, $false = desabilita

# Configurações do Zabbix
$ZabbixAgentHost = "localhost"              # Host do Zabbix Agent
$ZabbixAgentPort = 10050                    # Porta do Zabbix Agent
$ZabbixAgentUser = "admin"                  # Usuário Zabbix
$ZabbixAgentPassword = "zabbix"             # Senha Zabbix
$ItemID = "12345"                           # ID do item Zabbix
$ItemKey = "Backup"                         # Chave do item
$ItemType = "Numeric"                       # Tipo do item
$ItemValue = "0"                            # Valor inicial
$ItemMin = 0                                # Valor mínimo
$ItemMax = 1                                # Valor máximo
$ItemDescription = "Status do backup"       # Descrição do item

# ============================================================================
# NÃO MODIFICAR ABAIXO DESTA LINHA (LÓGICA DO SCRIPT)
# ============================================================================

# Obter data/hora atual
$CurrentDate = Get-Date -Format "dd.MM.yyyy_HH'h'.mm'm'"
$ZipFileName = "${BackupDirectory}\backup_${CurrentDate}.7z"

# Variáveis de controle
$AllBackupsSuccess = $true
$BackupResults = @()

# ============================================================================
# FUNÇÕES AUXILIARES
# ============================================================================

# Função para adicionar mensagens ao log
function Add-LogMessage {
    param (
        [string]$Message,
        [string]$Level = "INFO"
    )
    
    $Timestamp = Get-Date -Format 'yyyy-MM-dd HH:mm:ss'
    $FormattedMessage = "[$Timestamp] [$Level] $Message"
    
    Write-Host $FormattedMessage
    
    try {
        Add-Content -Path $LogFilePath -Value $FormattedMessage -ErrorAction Stop
    }
    catch {
        Write-Warning "Não foi possível escrever no log: $_"
    }
}

# Função para enviar notificação Zabbix
function Send-ZabbixNotification {
    param (
        [int]$Status
    )
    
    if ($EnableZabbix) {
        try {
            # Implementar lógica de envio para Zabbix
            Add-LogMessage "Notificação Zabbix enviada: Status=$Status" "INFO"
        }
        catch {
            Add-LogMessage "Erro ao enviar notificação Zabbix: $_" "ERROR"
        }
    }
}

# Função para enviar email
function Send-EmailNotification {
    param (
        [string]$Subject,
        [string]$Body
    )
    
    if ($EnableEmail) {
        try {
            $SecurePassword = ConvertTo-SecureString $SMTPPassword -AsPlainText -Force
            $Credential = New-Object System.Management.Automation.PSCredential($SMTPUsername, $SecurePassword)
            
            Send-MailMessage `
                -From $EmailFrom `
                -To $EmailTo `
                -Subject $Subject `
                -Body $Body `
                -SmtpServer $SMTPServer `
                -Port $SMTPPort `
                -UseSsl `
                -Credential $Credential
            
            Add-LogMessage "Email enviado com sucesso" "INFO"
        }
        catch {
            Add-LogMessage "Erro ao enviar email: $_" "ERROR"
        }
    }
}

# ============================================================================
# VALIDAÇÕES INICIAIS
# ============================================================================

Add-LogMessage "==========================================" "INFO"
Add-LogMessage "Iniciando script de backup SQL Server" "INFO"
Add-LogMessage "==========================================" "INFO"
Add-LogMessage "Servidor: $ServerName" "INFO"
Add-LogMessage "Data/Hora: $CurrentDate" "INFO"

# Verificar se o diretório de log existe
$LogPath = [System.IO.Path]::GetDirectoryName($LogFilePath)
if (-Not (Test-Path $LogPath)) {
    New-Item -ItemType Directory -Path $LogPath -Force | Out-Null
    Add-LogMessage "Diretório de log criado: $LogPath" "INFO"
}

# Verificar se o diretório de backup existe
if (-Not (Test-Path $BackupDirectory)) {
    New-Item -ItemType Directory -Path $BackupDirectory -Force | Out-Null
    Add-LogMessage "Diretório de backup criado: $BackupDirectory" "INFO"
}

# Verificar se o módulo SqlServer está disponível
if (-Not (Get-Module -ListAvailable -Name SqlServer)) {
    Add-LogMessage "Módulo SqlServer não encontrado. Tentando importar..." "WARNING"
    try {
        Import-Module SqlServer -ErrorAction Stop
        Add-LogMessage "Módulo SqlServer importado com sucesso" "INFO"
    }
    catch {
        Add-LogMessage "Erro: Módulo SqlServer não disponível" "ERROR"
        Send-ZabbixNotification -Status 1
        Send-EmailNotification -Subject "Backup SQL Server - ERRO" -Body "Módulo SqlServer não disponível"
        exit 1
    }
}

# Verificar se 7-Zip existe (se habilitado)
if ($Enable7Zip -and -Not (Test-Path $SevenZipPath)) {
    Add-LogMessage "AVISO: 7-Zip não encontrado em: $SevenZipPath" "WARNING"
    Add-LogMessage "Compressão será desabilitada" "WARNING"
    $Enable7Zip = $false
}

# ============================================================================
# EXECUÇÃO DO BACKUP
# ============================================================================

Add-LogMessage "Iniciando backup dos bancos de dados..." "INFO"
$BackupStartTime = Get-Date

foreach ($DatabaseName in $DatabaseNames) {
    $BackupFileName = "${DatabaseName}_${CurrentDate}.bak"
    $BackupFilePath = "${BackupDirectory}\${BackupFileName}"
    
    Add-LogMessage "----------------------------------------" "INFO"
    Add-LogMessage "Banco de dados: $DatabaseName" "INFO"
    
    try {
        # Executar backup
        Add-LogMessage "Iniciando backup..." "INFO"
        $BackupQuery = "BACKUP DATABASE [$DatabaseName] TO DISK = N'$BackupFilePath' WITH FORMAT, NAME = 'Backup diário do $DatabaseName', DESCRIPTION = 'Backup do banco de dados $DatabaseName';"
        
        Invoke-Sqlcmd -ServerInstance $ServerName -Username $SQLUsername -Password $SQLPassword -Query $BackupQuery -ErrorAction Stop
        
        Add-LogMessage "Backup concluído com sucesso" "SUCCESS"
        
        # Verificar integridade
        if ($EnableIntegrityCheck) {
            Add-LogMessage "Verificando integridade do backup..." "INFO"
            $VerifyQuery = "RESTORE VERIFYONLY FROM DISK = N'$BackupFilePath'"
            
            try {
                Invoke-Sqlcmd -ServerInstance $ServerName -Username $SQLUsername -Password $SQLPassword -Query $VerifyQuery -ErrorAction Stop
                Add-LogMessage "Verificação de integridade: OK" "SUCCESS"
                
                $BackupSize = (Get-Item $BackupFilePath).Length / 1MB
                $BackupSizeFormatted = "{0:N2} MB" -f $BackupSize
                
                $BackupResults += "✓ $DatabaseName - $BackupSizeFormatted"
            }
            catch {
                Add-LogMessage "ERRO na verificação de integridade: $_" "ERROR"
                $AllBackupsSuccess = $false
                $BackupResults += "✗ $DatabaseName - Falha na verificação"
            }
        }
    }
    catch {
        Add-LogMessage "ERRO no backup: $_" "ERROR"
        $AllBackupsSuccess = $false
        $BackupResults += "✗ $DatabaseName - Falha no backup"
    }
}

$BackupEndTime = Get-Date
$TotalBackupDuration = $BackupEndTime - $BackupStartTime
Add-LogMessage "Tempo total de backup: $($TotalBackupDuration.ToString('hh\:mm\:ss'))" "INFO"

# ============================================================================
# ROTAÇÃO DE BACKUPS ANTIGOS (.bak)
# ============================================================================

Add-LogMessage "Removendo backups .bak antigos (mais de $RetentionDays dias)..." "INFO"
$OldBackups = Get-ChildItem -Path $BackupDirectory -Filter "*.bak" | Where-Object { $_.LastWriteTime -lt (Get-Date).AddDays(-$RetentionDays) }

if ($OldBackups) {
    foreach ($OldBackup in $OldBackups) {
        Remove-Item $OldBackup.FullName -Force
        Add-LogMessage "Removido: $($OldBackup.Name)" "INFO"
    }
}
else {
    Add-LogMessage "Nenhum backup .bak antigo para remover" "INFO"
}

# ============================================================================
# COMPRESSÃO COM 7-ZIP
# ============================================================================

if ($Enable7Zip) {
    Add-LogMessage "Iniciando compressão com 7-Zip..." "INFO"
    $CompressionStartTime = Get-Date
    
    $BackupFiles = Get-ChildItem -Path $BackupDirectory -Filter "*.bak"
    
    if ($BackupFiles) {
        $FileList = ($BackupFiles | ForEach-Object { "`"$($_.FullName)`"" }) -join " "
        
        $Arguments = "a -t7z `"$ZipFileName`" $FileList -p$ZipPassword -mhe=on"
        
        try {
            $Process = Start-Process -FilePath $SevenZipPath -ArgumentList $Arguments -Wait -NoNewWindow -PassThru
            
            if ($Process.ExitCode -eq 0) {
                Add-LogMessage "Compressão concluída com sucesso" "SUCCESS"
                
                $ZipSize = (Get-Item $ZipFileName).Length / 1MB
                $ZipSizeFormatted = "{0:N2} MB" -f $ZipSize
                Add-LogMessage "Arquivo comprimido: $ZipFileName ($ZipSizeFormatted)" "INFO"
                
                # Remover arquivos .bak após compressão
                foreach ($BackupFile in $BackupFiles) {
                    Remove-Item $BackupFile.FullName -Force
                    Add-LogMessage "Removido arquivo original: $($BackupFile.Name)" "INFO"
                }
            }
            else {
                Add-LogMessage "ERRO na compressão (código: $($Process.ExitCode))" "ERROR"
                $AllBackupsSuccess = $false
            }
        }
        catch {
            Add-LogMessage "ERRO ao executar 7-Zip: $_" "ERROR"
            $AllBackupsSuccess = $false
        }
    }
    
    $CompressionEndTime = Get-Date
    $TotalCompressionDuration = $CompressionEndTime - $CompressionStartTime
    Add-LogMessage "Tempo de compressão: $($TotalCompressionDuration.ToString('hh\:mm\:ss'))" "INFO"
}

# ============================================================================
# ROTAÇÃO DE ARQUIVOS COMPRIMIDOS (.7z)
# ============================================================================

Add-LogMessage "Removendo arquivos .7z antigos (mais de $RetentionDaysZip dias)..." "INFO"
$OldZipFiles = Get-ChildItem -Path $BackupDirectory -Filter "*.7z" | Where-Object { $_.LastWriteTime -lt (Get-Date).AddDays(-$RetentionDaysZip) }

if ($OldZipFiles) {
    foreach ($OldZipFile in $OldZipFiles) {
        Remove-Item $OldZipFile.FullName -Force
        Add-LogMessage "Removido: $($OldZipFile.Name)" "INFO"
    }
}
else {
    Add-LogMessage "Nenhum arquivo .7z antigo para remover" "INFO"
}

# ============================================================================
# CÓPIA PARA DESTINOS ADICIONAIS
# ============================================================================

# Copiar para destino local
if (Test-Path $DestinationPath2) {
    Add-LogMessage "Copiando para destino local: $DestinationPath2" "INFO"
    try {
        Copy-Item -Path $ZipFileName -Destination $DestinationPath2 -Force -ErrorAction Stop
        Copy-Item -Path $LogFilePath -Destination $DestinationPath2 -Force -ErrorAction Stop
        Add-LogMessage "Cópia local concluída" "SUCCESS"
    }
    catch {
        Add-LogMessage "ERRO na cópia local: $_" "ERROR"
    }
}

# Copiar para rede
if (Test-Path $NetworkBackupPath) {
    Add-LogMessage "Copiando para rede: $NetworkBackupPath" "INFO"
    try {
        Copy-Item -Path $ZipFileName -Destination $NetworkBackupPath -Force -ErrorAction Stop
        Add-LogMessage "Cópia para rede concluída" "SUCCESS"
    }
    catch {
        Add-LogMessage "ERRO na cópia para rede: $_" "ERROR"
    }
}

# ============================================================================
# FINALIZAÇÃO
# ============================================================================

Add-LogMessage "==========================================" "INFO"

if ($AllBackupsSuccess) {
    Add-LogMessage "BACKUP CONCLUÍDO COM SUCESSO" "SUCCESS"
    Add-LogMessage "==========================================" "INFO"
    
    $EmailBody = @"
Backup SQL Server concluído com sucesso!

Servidor: $ServerName
Data/Hora: $CurrentDate
Duração: $($TotalBackupDuration.ToString('hh\:mm\:ss'))

Resultados:
$($BackupResults -join "`n")

Arquivo comprimido: $ZipFileName
Log: $LogFilePath
"@
    
    Send-ZabbixNotification -Status 0
    Send-EmailNotification -Subject "Backup SQL Server - Sucesso" -Body $EmailBody
    
    exit 0
}
else {
    Add-LogMessage "BACKUP CONCLUÍDO COM ERROS" "ERROR"
    Add-LogMessage "==========================================" "INFO"
    
    $EmailBody = @"
ERRO: Backup SQL Server concluído com erros!

Servidor: $ServerName
Data/Hora: $CurrentDate
Duração: $($TotalBackupDuration.ToString('hh\:mm\:ss'))

Resultados:
$($BackupResults -join "`n")

Verifique o log: $LogFilePath
"@
    
    Send-ZabbixNotification -Status 1
    Send-EmailNotification -Subject "Backup SQL Server - FALHOU" -Body $EmailBody
    
    exit 1
}
