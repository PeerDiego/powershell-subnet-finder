# FindSubnets Scripts

This directory contains scripts for finding subnets within a given supernet using CSV data.

## Files

- **Find-SubnetsInSupernet.ps1** - Main script that finds subnets within a supernet
- **Test-FindSubnetsInSupernet.ps1** - Test script with examples
- **sample-networks.csv** - Sample CSV data for testing
- **README.md** - This documentation file

## Requirements

- PowerShell 5.1 or later
- IP-Utilities.ps1 (included in this project folder)
- CSV file with a "subnets" column containing CIDR notation (e.g., "192.168.1.0/24")

## Usage

### Basic Usage
```powershell
.\Find-SubnetsInSupernet.ps1 -Supernet "192.168.0.0/16" -CsvPath "networks.csv"
```

### Save Results to File
```powershell
.\Find-SubnetsInSupernet.ps1 -Supernet "10.0.0.0/8" -CsvPath "networks.csv" -OutputPath "filtered_subnets.csv"
```

### Run Tests
```powershell
.\Test-FindSubnetsInSupernet.ps1
```

## Parameters

### Find-SubnetsInSupernet.ps1

- **Supernet** (Required) - The supernet in CIDR notation to search within (e.g., "192.168.0.0/16")
- **CsvPath** (Required) - Path to the CSV file containing network data
- **OutputPath** (Optional) - Path to save filtered results. If not provided, results are displayed on console

## CSV Format

The CSV file must contain a column named "subnets" with CIDR notation values. The "subnets" column can contain:
- Single subnet: `192.168.1.0/24`
- Multiple subnets separated by commas: `192.168.1.0/24, 192.168.2.0/24`
- Multiple subnets separated by spaces: `192.168.1.0/24 192.168.2.0/24`  
- Mixed separators: `192.168.1.0/24, 192.168.2.0/24 10.0.1.0/24`

Other columns will be preserved in the output. If any subnet in a row matches the supernet, the entire row is included in results.

Example:
```csv
name,subnets,location,description
Network1,192.168.1.0/24,Office A,Single subnet
Network2,"192.168.2.0/25, 192.168.2.128/25",Office B,Multiple subnets with commas
Network3,10.0.1.0/24 10.0.2.0/24,Data Center,Multiple subnets with spaces
```

## Examples

### Example 1: Find all subnets within 192.168.0.0/16
```powershell
.\Find-SubnetsInSupernet.ps1 -Supernet "192.168.0.0/16" -CsvPath "sample-networks.csv"
```

This will find all rows where the subnet in the "subnets" column is a subnet of 192.168.0.0/16.

### Example 2: Corporate network analysis
```powershell
# Find all department subnets within the corporate supernet
.\Find-SubnetsInSupernet.ps1 -Supernet "10.0.0.0/8" -CsvPath "corporate_networks.csv" -OutputPath "department_subnets.csv"
```

## How It Works

1. The script imports the `Test-SubnetIsSubnetOf` function from IP-Utilities.ps1
2. Reads the specified CSV file and validates it has a "subnets" column
3. For each row, parses the "subnets" field to extract individual subnet values (handling comma and space separators)
4. Tests each individual subnet to see if it's a subnet of the provided supernet
5. If any subnet in a row matches, the entire row is included in results
6. Adds a "MatchingSubnets" column to output showing which specific subnets matched
7. Returns matching rows with all original columns preserved plus the new "MatchingSubnets" column
8. Optionally saves results to a new CSV file

## Error Handling

The script includes comprehensive error handling for:
- Missing or invalid supernet parameter
- CSV file not found or invalid format
- Missing "subnets" column
- Invalid subnet formats in the CSV
- Import errors for IP-Utilities.ps1

## Testing

Use the included test script to verify functionality:
```powershell
.\Test-FindSubnetsInSupernet.ps1
```

This will run several test cases using the sample data and show expected vs actual results.
