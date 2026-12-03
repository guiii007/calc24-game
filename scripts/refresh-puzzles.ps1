$ErrorActionPreference = 'Stop'
Set-Location (Join-Path $PSScriptRoot '..')
$catalog = 'puzzle-catalog.js'
$prefix = 'window.puzzleCatalog = '
$items = @()
if (Test-Path $catalog) {
    $json = ([IO.File]::ReadAllText((Resolve-Path $catalog))).Substring($prefix.Length).Trim().TrimEnd(';')
    $items = @(ConvertFrom-Json -InputObject $json)
}
$topics = @('garden birds','woodland animals','flower garden','mountain lake','country village','underwater coral','colorful butterflies','autumn forest','spring meadow','winter landscape','coastal lighthouse','fruit orchard')
$topic = $topics | Get-Random
$request = @{jsonrpc='2.0'; id=1; method='tools/call'; params=@{name='search_images'; arguments=@{query=$topic; page=(Get-Random -Minimum 1 -Maximum 6); llm_model='unknown'}}}
$response = Invoke-RestMethod -Uri 'https://stockcake.com/api/mcp' -Method Post -ContentType 'application/json' -Headers @{Accept='application/json, text/event-stream'} -Body ($request | ConvertTo-Json -Depth 6) -TimeoutSec 30
if ($response -is [string]) {
    $response = (($response -split '\n' | Where-Object { $_ -like 'data: *' } | Select-Object -Last 1).Substring(6)) | ConvertFrom-Json
}
$results = ($response.result.content[0].text | ConvertFrom-Json).results
New-Item -ItemType Directory -Path 'puzzles' -Force | Out-Null
foreach ($image in @($results | Where-Object { $_.id -and $_.id -notin $items.id } | Select-Object -First 4)) {
    $id = [long]$image.id
    $url = [uri]$image.preview_url
    if ($url.Scheme -ne 'https' -or $url.Host -ne 'images.stockcake.com') { continue }
    $file = "puzzles/$id.jpg"
    Invoke-WebRequest -Uri $url -OutFile $file -TimeoutSec 30
    $items += [pscustomobject]@{ id="$id"; file=$file; source=$image.page_url }
}
if (!$items.Count) { throw 'No puzzle images available' }
[IO.File]::WriteAllText((Join-Path $PWD $catalog), $prefix + (ConvertTo-Json -InputObject $items -Depth 3) + ';')
