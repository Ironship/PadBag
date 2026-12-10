# Copies shipped PadBag files into a local WoW AddOns folder.
param(
    [ValidateSet("forever", "retail", "classic_era", "anniversary")]
    [string]$Client = "forever"
)
$root = Split-Path $PSScriptRoot -Parent
$folderMap = @{
    forever     = "_forever_"
    retail      = "_retail_"
    classic_era = "_classic_era_"
    anniversary = "_anniversary_"
}
$dst = Join-Path "C:\Program Files (x86)\World of Warcraft" "$($folderMap[$Client])\Interface\AddOns\PadBag"
python -I (Join-Path $root "tools\package.py") --install $dst
