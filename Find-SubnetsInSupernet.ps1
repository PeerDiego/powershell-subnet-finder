#!/usr/bin/env pwsh
<#
.SYNOPSIS
Finds rows in a CSV file where the "subnets" column contains subnets that are part of a given supernet.

.DESCRIPTION
This script reads a CSV file and uses the Test-SubnetIsSubnetOf function to identify which rows
contain subnets that are subnets of the provided supernet parameter. The "subnets" column can 
contain multiple subnets separated by commas, spaces, or both (e.g., "192.168.1.0/24, 10.0.1.0/24" 
or "192.168.1.0/24 10.0.1.0/24"). If any subnet in a row matches, the entire row is included in results.

.PARAMETER Supernet
The supernet in CIDR notation (e.g., "192.168.0.0/16") to check against.

.PARAMETER CsvPath
Path to the CSV file containing the data. Must have a "subnets" column.

.PARAMETER OutputPath
Optional path to save the filtered results. If not provided, results are displayed on console.

.EXAMPLE
.\Find-SubnetsInSupernet.ps1 -Supernet "192.168.0.0/16" -CsvPath "C:\data\networks.csv"

Description
-----------
Finds all rows in networks.csv where the subnets column contains subnets of 192.168.0.0/16

.EXAMPLE
.\Find-SubnetsInSupernet.ps1 -Supernet "10.0.0.0/8" -CsvPath "C:\data\networks.csv" -OutputPath "C:\output\filtered.csv"

Description
-----------
Finds all matching subnets and saves the results to filtered.csv
#>

[CmdletBinding()]
param(
    [Parameter(Mandatory=$true, Position=0)]
    [ValidatePattern('^(([0-9]|[1-9][0-9]|1[0-9]{2}|2[0-4][0-9]|25[0-5])\.){3}([0-9]|[1-9][0-9]|1[0-9]{2}|2[0-4][0-9]|25[0-5])\/([0-9]|[1-2][0-9]|3[0-2])$')]
    [string]$Supernet,
    
    [Parameter(Mandatory=$true, Position=1)]
    [ValidateScript({Test-Path $_ -PathType Leaf})]
    [string]$CsvPath,
    
    [Parameter(Mandatory=$false)]
    [string]$OutputPath
)

# Import the IP-Utilities functions
$ipUtilitiesPath = Join-Path $PSScriptRoot "IP-Utilities.ps1"
if (-not (Test-Path $ipUtilitiesPath)) {
    Write-Error "IP-Utilities.ps1 not found at $ipUtilitiesPath. Please ensure the file exists."
    exit 1
}

try {
    . $ipUtilitiesPath
    Write-Verbose "Successfully imported IP-Utilities.ps1"
}
catch {
    Write-Error "Failed to import IP-Utilities.ps1: $($_.Exception.Message)"
    exit 1
}

# Validate that Test-SubnetIsSubnetOf function is available
if (-not (Get-Command Test-SubnetIsSubnetOf -ErrorAction SilentlyContinue)) {
    Write-Error "Test-SubnetIsSubnetOf function not found. Please check IP-Utilities.ps1."
    exit 1
}

Write-Host "Searching for subnets of $Supernet in $CsvPath..." -ForegroundColor Green

try {
    # Read the CSV file
    $csvData = Import-Csv -Path $CsvPath
    Write-Verbose "Successfully imported CSV with $($csvData.Count) rows"
    
    # Check if 'subnets' column exists
    $headers = $csvData | Get-Member -MemberType NoteProperty | Select-Object -ExpandProperty Name
    if ('subnets' -notin $headers) {
        Write-Error "CSV file does not contain a 'subnets' column. Available columns: $($headers -join ', ')"
        exit 1
    }
    
    # Filter rows where subnet is a subnet of the supernet
    $matchingRows = @()
    $processedCount = 0
    
    foreach ($row in $csvData) {
        $processedCount++
        Write-Progress -Activity "Processing CSV rows" -Status "Row $processedCount of $($csvData.Count)" -PercentComplete (($processedCount / $csvData.Count) * 100)
        
        $subnetsField = $row.subnets
        
        # Skip empty or null subnet values
        if ([string]::IsNullOrWhiteSpace($subnetsField)) {
            Write-Verbose "Skipping row ${processedCount}: empty subnet value"
            continue
        }
        
        # Parse multiple subnets - split by comma and/or space, then clean up
        $individualSubnets = $subnetsField -split '[,\s]+' | Where-Object { -not [string]::IsNullOrWhiteSpace($_) }
        
        if ($individualSubnets.Count -eq 0) {
            Write-Verbose "Skipping row ${processedCount}: no valid subnets found after parsing"
            continue
        }
        
        $rowHasMatch = $false
        $matchingSubnetsInRow = @()
        
        foreach ($subnet in $individualSubnets) {
            $subnet = $subnet.Trim()
            
            # Validate subnet format (basic CIDR check)
            if ($subnet -notmatch '^(([0-9]|[1-9][0-9]|1[0-9]{2}|2[0-4][0-9]|25[0-5])\.){3}([0-9]|[1-9][0-9]|1[0-9]{2}|2[0-4][0-9]|25[0-5])\/([0-9]|[1-2][0-9]|3[0-2])$') {
                Write-Warning "Row ${processedCount}: Invalid subnet format '$subnet' - skipping this subnet"
                continue
            }
            
            try {
                # Test if this subnet is a subnet of the supernet
                $isSubnet = Test-SubnetIsSubnetOf -ChildSubnet $subnet -ParentSubnet $Supernet
                
                if ($isSubnet) {
                    Write-Verbose "Match found: $subnet is a subnet of $Supernet"
                    $rowHasMatch = $true
                    $matchingSubnetsInRow += $subnet
                }
            }
            catch {
                Write-Warning "Row ${processedCount}: Error testing subnet '$subnet' - $($_.Exception.Message)"
                continue
            }
        }
        
        # If any subnet in this row matched, add the row to results
        if ($rowHasMatch) {
            # Add a property to track which specific subnets matched
            $rowWithMatches = $row.PSObject.Copy()
            Add-Member -InputObject $rowWithMatches -MemberType NoteProperty -Name "MatchingSubnets" -Value ($matchingSubnetsInRow -join ', ') -Force
            $matchingRows += $rowWithMatches
        }
    }
    
    Write-Progress -Activity "Processing CSV rows" -Completed
    
    # Output results
    Write-Host "`nFound $($matchingRows.Count) matching rows out of $($csvData.Count) total rows." -ForegroundColor Cyan
    
    if ($matchingRows.Count -eq 0) {
        Write-Host "No subnets found that are subnets of $Supernet" -ForegroundColor Yellow
        return
    }
    
    if ($OutputPath) {
        # Save to file
        $matchingRows | Export-Csv -Path $OutputPath -NoTypeInformation
        Write-Host "Results saved to: $OutputPath" -ForegroundColor Green
    } else {
        # Display on console
        Write-Host "`nMatching rows:" -ForegroundColor Green
        $matchingRows | Format-Table -AutoSize
    }
    
    # Summary of found subnets
    Write-Host "`nSummary of matching subnets:" -ForegroundColor Magenta
    $allMatchingSubnets = $matchingRows | Select-Object -ExpandProperty MatchingSubnets | 
        ForEach-Object { $_ -split ', ' } | 
        Sort-Object -Unique
    
    $allMatchingSubnets | ForEach-Object {
        Write-Host "  $_" -ForegroundColor White
    }
}
catch {
    Write-Error "An error occurred while processing the CSV file: $($_.Exception.Message)"
    exit 1
}
