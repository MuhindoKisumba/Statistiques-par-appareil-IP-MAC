#!/usr/bin/env pwsh

# STATISTIQUES INTERNET RÉSEAU
# Ubuntu + PowerShell Core
# ==============================

$Date = Get-Date -Format "yyyy-MM-dd HH:mm:ss"
$ReportFile = "/tmp/internet_usage_report.txt"

Write-Host "Analyse de la consommation Internet - $Date"
Write-Host "---------------------------------------------"

# Vérification des droits root
if ($EUID -ne 0) {
    Write-Error "Ce script doit être exécuté en root (sudo)"
    exit 1
}

# Création de la chaîne iptables si inexistante
iptables -N NET_STATS 2>/dev/null
iptables -C FORWARD -j NET_STATS 2>/dev/null || iptables -A FORWARD -j NET_STATS

# Lecture des statistiques
$iptablesOutput = iptables -L NET_STATS -v -n -x

$stats = @()

foreach ($line in $iptablesOutput) {
    if ($line -match "^\s*(\d+)\s+(\d+)\s+.*\s+(\d+\.\d+\.\d+\.\d+)") {
        $packets = $matches[1]
        $bytes = $matches[2]
        $ip = $matches[3]

        $stats += [PSCustomObject]@{
            IP = $ip
            Packets = $packets
            Bytes = $bytes
            MegaBytes = [math]::Round($bytes / 1MB, 2)
        }
    }
}

# Affichage console
$stats | Sort-Object MegaBytes -Descending | Format-Table -AutoSize

# Génération rapport
"RAPPORT DE CONSOMMATION INTERNET - $Date" | Out-File $ReportFile
"------------------------------------------------" | Out-File $ReportFile -Append

$stats | Sort-Object MegaBytes -Descending |
ForEach-Object {
    "IP: $($_.IP) | Trafic: $($_.MegaBytes) MB | Paquets: $($_.Packets)" |
    Out-File $ReportFile -Append
}

Write-Host ""
Write-Host "Rapport généré : $ReportFile"

