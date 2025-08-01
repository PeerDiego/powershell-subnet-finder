Function Convert-IPv4AddressToBinaryString {
    Param(
        [IPAddress]$IPAddress='0.0.0.0'
    )
    $addressBytes=$IPAddress.GetAddressBytes()

    $strBuilder=New-Object -TypeName Text.StringBuilder
    foreach($byte in $addressBytes){
        $8bitString=[Convert]::ToString($byte,2).PadRight(8,'0')
        [void]$strBuilder.Append($8bitString)
    }
    Write-Output $strBuilder.ToString()
}

Function ConvertIPv4ToInt {
    [CmdletBinding()]
    Param(
        [String]$IPv4Address
    )
    Try{
        $ipAddress=[IPAddress]::Parse($IPv4Address)

        $bytes=$ipAddress.GetAddressBytes()
        [Array]::Reverse($bytes)

        [System.BitConverter]::ToUInt32($bytes,0)
    }Catch{
        Write-Error -Exception $_.Exception `
            -Category $_.CategoryInfo.Category
    }
}

Function ConvertIntToIPv4 {
    [CmdletBinding()]
    Param(
        [uint32]$Integer
    )
    Try{
        $bytes=[System.BitConverter]::GetBytes($Integer)
        [Array]::Reverse($bytes)
        ([IPAddress]($bytes)).ToString()
    }Catch{
        Write-Error -Exception $_.Exception `
            -Category $_.CategoryInfo.Category
    }
}

<#
.SYNOPSIS
Add an integer to an IP Address and get the new IP Address.

.DESCRIPTION
Add an integer to an IP Address and get the new IP Address.

.PARAMETER IPv4Address
The IP Address to add an integer to.

.PARAMETER Integer
An integer to add to the IP Address. Can be a positive or negative number.

.EXAMPLE
Add-IntToIPv4Address -IPv4Address 10.10.0.252 -Integer 10

10.10.1.6

Description
-----------
This command will add 10 to the IP Address 10.10.0.1 and return the new IP Address.

.EXAMPLE
Add-IntToIPv4Address -IPv4Address 192.168.1.28 -Integer -100

192.168.0.184

Description
-----------
This command will subtract 100 from the IP Address 192.168.1.28 and return the new IP Address.
#>
Function Add-IntToIPv4Address {
    Param(
        [String]$IPv4Address,

        [int64]$Integer
    )
    Try{
        $ipInt=ConvertIPv4ToInt -IPv4Address $IPv4Address `
            -ErrorAction Stop
        $ipInt+=$Integer

        ConvertIntToIPv4 -Integer $ipInt
    }Catch{
        Write-Error -Exception $_.Exception `
            -Category $_.CategoryInfo.Category
    }
}

Function CIDRToNetMask {
    [CmdletBinding()]
    Param(
        [ValidateRange(0,32)]
        [int16]$PrefixLength=0
    )
    $bitString=('1' * $PrefixLength).PadRight(32,'0')

    $strBuilder=New-Object -TypeName Text.StringBuilder

    for($i=0;$i -lt 32;$i+=8){
        $8bitString=$bitString.Substring($i,8)
        [void]$strBuilder.Append("$([Convert]::ToInt32($8bitString,2)).")
    }

    $strBuilder.ToString().TrimEnd('.')
}

Function NetMaskToCIDR {
    [CmdletBinding()]
    Param(
        [String]$SubnetMask='255.255.255.0'
    )
    $byteRegex='^(0|128|192|224|240|248|252|254|255)$'
    $invalidMaskMsg="Invalid SubnetMask specified [$SubnetMask]"
    Try{
        $netMaskIP=[IPAddress]$SubnetMask
        $addressBytes=$netMaskIP.GetAddressBytes()

        $strBuilder=New-Object -TypeName Text.StringBuilder

        $lastByte=255
        foreach($byte in $addressBytes){

        # Validate byte matches net mask value
        if($byte -notmatch $byteRegex){
            Write-Error -Message $invalidMaskMsg `
            -Category InvalidArgument `
            -ErrorAction Stop
        }elseif($lastByte -ne 255 -and $byte -gt 0){
            Write-Error -Message $invalidMaskMsg `
                -Category InvalidArgument `
                -ErrorAction Stop
        }

        [void]$strBuilder.Append([Convert]::ToString($byte,2))
        $lastByte=$byte
        }

        ($strBuilder.ToString().TrimEnd('0')).Length
    }Catch{
        Write-Error -Exception $_.Exception `
            -Category $_.CategoryInfo.Category
    }
}

<#
.SYNOPSIS
Get information about an IPv4 subnet based on an IP Address and a subnet mask or prefix length

.DESCRIPTION
Get information about an IPv4 subnet based on an IP Address and a subnet mask or prefix length

.PARAMETER IPAddress
The IP Address to use for determining subnet information. 

.PARAMETER PrefixLength
The prefix length of the subnet.

.PARAMETER SubnetMask
The subnet mask of the subnet.

.EXAMPLE
Get-IPv4Subnet -IPAddress 192.168.34.76 -SubnetMask 255.255.128.0

CidrID       : 192.168.0.0/17
NetworkID    : 192.168.0.0
SubnetMask   : 255.255.128.0
PrefixLength : 17
HostCount    : 32766
FirstHostIP  : 192.168.0.1
LastHostIP   : 192.168.127.254
Broadcast    : 192.168.127.255

Description
-----------
This command will get the subnet information about the IPAddress 192.168.34.76, with the subnet mask of 255.255.128.0

.EXAMPLE
Get-IPv4Subnet -IPAddress 10.3.40.54 -PrefixLength 25

CidrID       : 10.3.40.0/25
NetworkID    : 10.3.40.0
SubnetMask   : 255.255.255.128
PrefixLength : 25
HostCount    : 126
FirstHostIP  : 10.3.40.1
LastHostIP   : 10.3.40.126
Broadcast    : 10.3.40.127

Description
-----------
This command will get the subnet information about the IPAddress 10.3.40.54, with the subnet prefix length of 25.

#>
Function Get-IPv4Subnet {
    [CmdletBinding(DefaultParameterSetName='PrefixLength')]
    Param(
        [Parameter(Mandatory=$true,Position=0)]
        [IPAddress]$IPAddress,

        [Parameter(Position=1,ParameterSetName='PrefixLength')]
        [Int16]$PrefixLength=24,

        [Parameter(Position=1,ParameterSetName='SubnetMask')]
        [IPAddress]$SubnetMask
    )
    Begin{
        function _determineIpIsPrivate ($IPAddress) {
        [regex] $privateIpRgx = '(^127\.)|(^10\.)|(^172\.1[6-9]\.)|(^172\.2[0-9]\.)|(^172\.3[0-1]\.)|(^192\.168\.)'
        return [bool]($IPAddress -match $privateIpRgx)
        }
    }
    Process{
        Try{
        if($PSCmdlet.ParameterSetName -eq 'SubnetMask'){
            $PrefixLength=NetMaskToCidr -SubnetMask $SubnetMask `
                -ErrorAction Stop
        }else{
            $SubnetMask=CIDRToNetMask -PrefixLength $PrefixLength `
                -ErrorAction Stop
        }
        
        $netMaskInt=ConvertIPv4ToInt -IPv4Address $SubnetMask     
        $ipInt=ConvertIPv4ToInt -IPv4Address $IPAddress
        
        $networkID=ConvertIntToIPv4 -Integer ($netMaskInt -band $ipInt)

        $privateIp = _determineIpIsPrivate -IPAddress $networkID

        $maxHosts=[math]::Pow(2,(32-$PrefixLength)) - 2
        $broadcast=Add-IntToIPv4Address -IPv4Address $networkID `
            -Integer ($maxHosts+1)

        $firstIP=Add-IntToIPv4Address -IPv4Address $networkID -Integer 1
        $lastIP=Add-IntToIPv4Address -IPv4Address $broadcast -Integer -1

        if($PrefixLength -eq 32){
            $broadcast=$networkID
            $firstIP=$null
            $lastIP=$null
            $maxHosts=0
        }

        $outputObject=New-Object -TypeName PSObject 

        $memberParam=@{
            InputObject=$outputObject;
            MemberType='NoteProperty';
            Force=$true;
        }
        Add-Member @memberParam -Name CidrID -Value "$networkID/$PrefixLength"
        Add-Member @memberParam -Name NetworkID -Value $networkID
        Add-Member @memberParam -Name SubnetMask -Value $SubnetMask
        Add-Member @memberParam -Name PrefixLength -Value $PrefixLength
        Add-Member @memberParam -Name HostCount -Value $maxHosts
        Add-Member @memberParam -Name FirstHostIP -Value $firstIP
        Add-Member @memberParam -Name LastHostIP -Value $lastIP
        Add-Member @memberParam -Name Broadcast -Value $broadcast
        Add-Member @memberParam -Name PrivateIP -Value $privateIp

        Write-Output $outputObject
        }Catch{
        Write-Error -Exception $_.Exception `
            -Category $_.CategoryInfo.Category
        }
    }
    End{}
}


Function Get-IPsInRange {
	[CmdletBinding(DefaultParameterSetName="IPAddress")]
	PARAM (
		[Parameter(ParameterSetName="IPAddress",Mandatory=$True)]
		[string]
		$IPAddress,
		
		[Parameter(ParameterSetName="IPAddress",Mandatory=$False)]
		[string]
		$Mask,
		
		[Parameter(ParameterSetName="StartEnd",Mandatory=$True)]
		[string]
		$Start,
		
		[Parameter(ParameterSetName="StartEnd",Mandatory=$True)]
		[string]
		$End
	)
	
	BEGIN {
		# Pure IPv4 Address
		$IPv4Regex = "^(([0-9]|[1-9][0-9]|1[0-9]{2}|2[0-4][0-9]|25[0-5])\.){3}([0-9]|[1-9][0-9]|1[0-9]{2}|2[0-4][0-9]|25[0-5])$"
		$RangeRegex = "({0})-({1})" -f $IPv4Regex.Replace('$',''), $IPv4Regex.Replace('^','')
		
		if ($PSCmdlet.ParameterSetName -eq "StartEnd") {
			# Handle Start-End parameter set
			$startaddr = ConvertIPv4ToInt -IPv4Address $Start
			$endaddr = ConvertIPv4ToInt -IPv4Address $End
		}
		elseif ($IPAddress -match $IPv4Regex) {
			# Pure IP Address - will be handled in PROCESS block
		}
		elseif ($IPAddress -match "^(([0-9]|[1-9][0-9]|1[0-9]{2}|2[0-4][0-9]|25[0-5])\.){3}([0-9]|[1-9][0-9]|1[0-9]{2}|2[0-4][0-9]|25[0-5])(\/([0-9]|[1-2][0-9]|3[0-2]))$") {
			# IP Address with CIDR block
			$cidr = [int]$matches[5]
			Write-Verbose "CIDR is $cidr"
			$temp = $IPAddress -match "^(([0-9]|[1-9][0-9]|1[0-9]{2}|2[0-4][0-9]|25[0-5])\.){3}([0-9]|[1-9][0-9]|1[0-9]{2}|2[0-4][0-9]|25[0-5])"
			$IPAddress = $matches[0]
			Write-Verbose "IP is $IPAddress"
		}
		elseif ($IPAddress -match $RangeRegex) {
			# IP Range format: 192.168.1.1-192.168.1.100
			$startaddr = ConvertIPv4ToInt -IPv4Address $matches[1]
			$endaddr = ConvertIPv4ToInt -IPv4Address $matches[5]
		}
	}
	
	PROCESS {
		# Handle subnet/CIDR calculations if not already done in BEGIN
		if ($null -eq $startaddr -or $null -eq $endaddr) {
			if ($PSBoundParameters.ContainsKey("IPAddress")) {
				# Use Get-IPv4Subnet for consistent subnet calculation
				if ($PSBoundParameters.ContainsKey("Mask")) {
					$subnetInfo = Get-IPv4Subnet -IPAddress $IPAddress -SubnetMask $Mask
				} 
				elseif ($cidr -gt 0) {
					$subnetInfo = Get-IPv4Subnet -IPAddress $IPAddress -PrefixLength $cidr
				}
				else {
					# Default to /32 (single host)
					$subnetInfo = Get-IPv4Subnet -IPAddress $IPAddress -PrefixLength 32
				}
				
				$startaddr = ConvertIPv4ToInt -IPv4Address $subnetInfo.NetworkID
				$endaddr = ConvertIPv4ToInt -IPv4Address $subnetInfo.Broadcast
			}
		}
		
		# Generate the IP range
		for ($i = $startaddr; $i -le $endaddr; $i++) { 
			ConvertIntToIPv4 -Integer $i
		}
	}
}
# Get-IPsInRange -IPAddress "192.168.0.0/30"
# 192.168.0.0
# 192.168.0.1
# 192.168.0.2
# 192.168.0.3

# Get-IPsInRange -IPAddress "192.168.0.4" -Mask "255.255.255.254"
# 192.168.0.4
# 192.168.0.5

function Test-SubnetIsSubnetOf {
    [CmdletBinding()]
    param(
        [Parameter(Mandatory=$true)]
        [string]$ChildSubnet,      # e.g., "192.168.1.0/25"
        
        [Parameter(Mandatory=$true)]
        [string]$ParentSubnet      # e.g., "192.168.0.0/16"
    )
    
    # Parse CIDR notation
    $childNet, $childPrefix = $ChildSubnet -split '/'
    $parentNet, $parentPrefix = $ParentSubnet -split '/'
    
    # Get subnet information for both
    $childInfo = Get-IPv4Subnet -IPAddress $childNet -PrefixLength ([int]$childPrefix)
    $parentInfo = Get-IPv4Subnet -IPAddress $parentNet -PrefixLength ([int]$parentPrefix)
    
    # Child must have longer prefix (more specific/smaller subnet)
    if ([int]$childPrefix -le [int]$parentPrefix) {
        return $false
    }
    
    # Check if child's network and broadcast are within parent's range
    $childNetworkInParent = Test-IPInSubnet -Subnet $parentInfo.NetworkID -SubnetMask $parentInfo.SubnetMask -IPAddress $childInfo.NetworkID
    $childBroadcastInParent = Test-IPInSubnet -Subnet $parentInfo.NetworkID -SubnetMask $parentInfo.SubnetMask -IPAddress $childInfo.Broadcast
    
    return ($childNetworkInParent -and $childBroadcastInParent)
}
# Is 192.168.1.0/25 a subnet of 192.168.0.0/16?
# Test-SubnetIsSubnetOf -ChildSubnet "192.168.1.0/25" -ParentSubnet "192.168.0.0/16"
# Returns: True

# Is 10.0.0.0/16 a subnet of 192.168.0.0/24?
# Test-SubnetIsSubnetOf -ChildSubnet "10.0.0.0/16" -ParentSubnet "192.168.0.0/24"
# Returns: False




# using namespace System.Net
# ChatGPT says this line isn't necessary
$subnetMaskHashTable = @{
    '8'  = '255.0.0.0'
    '9'  = '255.128.0.0'
    '10' = '255.192.0.0'
    '11' = '255.224.0.0'
    '12' = '255.240.0.0'
    '13' = '255.248.0.0'
    '14' = '255.252.0.0'
    '15' = '255.254.0.0'
    '16' = '255.255.0.0'
    '17' = '255.255.128.0'
    '18' = '255.255.192.0'
    '19' = '255.255.224.0'
    '20' = '255.255.240.0'
    '21' = '255.255.248.0'
    '22' = '255.255.252.0'
    '23' = '255.255.254.0'
    '24' = '255.255.255.0'
    '25' = '255.255.255.128'
    '26' = '255.255.255.192'
    '27' = '255.255.255.224'
    '28' = '255.255.255.240'
    '29' = '255.255.255.248'
    '30' = '255.255.255.252'
    '31' = '255.255.255.254'
    '32' = '255.255.255.255'
}

function Test-IPInSubnet {
    [CmdletBinding()]
    param(
        [Parameter(
            Position = 0, 
            Mandatory, 
            ValueFromPipelineByPropertyName
        )]
        [ValidateNotNull()]
        [IPAddress]
        $Subnet = "172.20.76.0",

        [Parameter(
            Position = 1, 
            Mandatory, 
            ValueFromPipelineByPropertyName
        )]
        [Alias('Mask')]
        [ValidateNotNull()]
        [IPAddress]
        $SubnetMask = "255.255.254.0",

        [Parameter(
            Position = 0, 
            Mandatory, 
            ValueFromPipeline,
            ValueFromPipelineByPropertyName
        )]
        [Alias('Address')]
        [ValidateNotNull()]
        [IPAddress]
        $IPAddress = "172.20.76.5"
    )
    process {
        $Subnet.Address -eq ($IPAddress.Address -band $SubnetMask.Address)
    }
}



function Replace-IPv4OctetsWithX {
    param(
        [string]$IPAddress,
        [int]$NumOctets = 2
    )
    if (-not $IPAddress) {
        return
    }
    if ($NumOctets -lt 0 -or $NumOctets -gt 3) {
        throw "Invalid value for NumOctets parameter. Must be between 0 and 3."
    }

    $octets = $IPAddress.Split('.')
    for ($i = 3; $i -ge 3 - $NumOctets + 1; $i--) {
        $octets[$i] = 'x'
    }
    $newIPAddress = $octets -join '.'

    return $newIPAddress
}
# Default behavior (replace 2 octets)
# Replace-IPv4OctetsWithX.ps1 -IPAddress "192.168.1.100"
# Returns: "192.168.x.x"

# Replace 1 octet
# Replace-IPv4OctetsWithX.ps1 -IPAddress "192.168.1.100" -NumOctets 1
# Returns: "192.168.1.x"

# Replace 3 octets
# Replace-IPv4OctetsWithX.ps1 -IPAddress "192.168.1.100" -NumOctets 3
# Returns: "192.x.x.x"