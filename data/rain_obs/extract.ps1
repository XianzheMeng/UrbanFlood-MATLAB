# Extract byte-equivalent ASCII rows, using the end-of-interval UTC stamp.
# Usage: pwsh -File extract.ps1 -Archive <folder> -Output <new folder>
param([Parameter(Mandatory)][string]$Archive,[Parameter(Mandatory)][string]$Output)
$ErrorActionPreference='Stop'
New-Item -ItemType Directory -Path $Output | Out-Null
$info=foreach($site in '8_SSW','13_S'){
  foreach($freq in 'subhourly01','hourly02'){
    $prefix=if($freq -eq 'hourly02'){'CRNH0203'}else{'CRNS0101-05'}
    $file="$prefix-2024-NC_Asheville_$site.txt"
    $url="https://www.ncei.noaa.gov/pub/data/uscrn/products/$freq/2024/$file"
    $path=Join-Path $Archive $file
    if(!(Test-Path $path)){Invoke-WebRequest $url -OutFile $path}
    $target=Join-Path $Output $file
    $lines=foreach($line in [IO.File]::ReadLines((Resolve-Path $path).Path)){
       $stamp=$line.Substring(6,13)
       if($stamp -gt '20240925 0000' -and $stamp -le '20240928 0000'){$line}
    }
    $lines | Set-Content -Encoding ascii $target
    [pscustomobject]@{station=$site;product=$freq;url=$url;fullHash=(Get-FileHash $path).Hash;subsetHash=(Get-FileHash $target).Hash;rows=$lines.Count;extracted=(Get-Date -Format o)}
  }
}
$info | Export-Csv (Join-Path $Output 'sources.csv') -NoTypeInformation -Encoding utf8
