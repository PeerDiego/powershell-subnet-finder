#!/usr/bin/env pwsh
<#
.SYNOPSIS
Test script for Find-SubnetsInSupernet.ps1

.DESCRIPTION
This script demonstrates how to use Find-SubnetsInSupernet.ps1 with sample data.
It tests finding subnets within different supernets.
#>

$scriptPath = Join-Path $PSScriptRoot "Find-SubnetsInSupernet.ps1"
$sampleCsv = Join-Path $PSScriptRoot "sample-networks.csv"
$multiSampleCsv = Join-Path $PSScriptRoot "sample-networks-multi.csv"

Write-Host "=== Testing Find-SubnetsInSupernet.ps1 ===" -ForegroundColor Cyan
Write-Host ""

# Test 1: Find subnets within 192.168.0.0/16
Write-Host "Test 1: Finding subnets within 192.168.0.0/16" -ForegroundColor Yellow
Write-Host "Expected: Should find Network1 (192.168.1.0/24), Network2 (192.168.2.0/25), Network5 (192.168.1.128/25), Network7 (192.168.3.0/24)" -ForegroundColor Gray
& $scriptPath -Supernet "192.168.0.0/16" -CsvPath $sampleCsv

Write-Host ""
Write-Host "======================================" -ForegroundColor Cyan
Write-Host ""

# Test 2: Find subnets within 10.0.0.0/8
Write-Host "Test 2: Finding subnets within 10.0.0.0/8" -ForegroundColor Yellow
Write-Host "Expected: Should find Network3 (10.0.1.0/24), Network6 (10.5.0.0/16)" -ForegroundColor Gray
& $scriptPath -Supernet "10.0.0.0/8" -CsvPath $sampleCsv

Write-Host ""
Write-Host "======================================" -ForegroundColor Cyan
Write-Host ""

# Test 3: Find subnets within 172.16.0.0/16
Write-Host "Test 3: Finding subnets within 172.16.0.0/16" -ForegroundColor Yellow
Write-Host "Expected: Should find Network4 (172.16.10.0/28), Network8 (172.16.0.0/24)" -ForegroundColor Gray
& $scriptPath -Supernet "172.16.0.0/16" -CsvPath $sampleCsv

Write-Host ""
Write-Host "======================================" -ForegroundColor Cyan
Write-Host ""

# Test 4: Find subnets within a very specific supernet that should have no matches
Write-Host "Test 4: Finding subnets within 203.0.113.0/24 (should find nothing)" -ForegroundColor Yellow
Write-Host "Expected: Should find no matches" -ForegroundColor Gray
& $scriptPath -Supernet "203.0.113.0/24" -CsvPath $sampleCsv

Write-Host ""
Write-Host "=== Tests Complete ===" -ForegroundColor Cyan

Write-Host ""
Write-Host "=== Testing Multi-Subnet Support ===" -ForegroundColor Cyan
Write-Host ""

# Test 5: Multi-subnet CSV with 192.168.0.0/16
Write-Host "Test 5: Multi-subnet CSV - Finding subnets within 192.168.0.0/16" -ForegroundColor Yellow
Write-Host "Expected: Should find multiple rows with various combinations" -ForegroundColor Gray
& $scriptPath -Supernet "192.168.0.0/16" -CsvPath $multiSampleCsv

Write-Host ""
Write-Host "======================================" -ForegroundColor Cyan
Write-Host ""

# Test 6: Multi-subnet CSV with 10.0.0.0/8
Write-Host "Test 6: Multi-subnet CSV - Finding subnets within 10.0.0.0/8" -ForegroundColor Yellow
Write-Host "Expected: Should find rows with 10.x subnets" -ForegroundColor Gray
& $scriptPath -Supernet "10.0.0.0/8" -CsvPath $multiSampleCsv

Write-Host ""
Write-Host "=== All Tests Complete ===" -ForegroundColor Cyan
