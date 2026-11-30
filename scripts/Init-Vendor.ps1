# Initializes the gitignored vendor/ checkouts agents read as upstream source.
# Sparse + blobless: only the paths below are materialized; nothing here is a build input.
# Upstream solution files are pruned after checkout so code-intelligence tools load
# UnityExtension.slnx instead of the first solution they find under the workspace.
# PowerToys is pinned to the release matching the locally installed app: Command Palette ships
# with PowerToys, so that tag is the source the installed host actually runs.
param([switch]$Update)

$ErrorActionPreference = 'Stop'

$vendor = Join-Path (Join-Path $PSScriptRoot '..') 'vendor'

# The installed winget/MSIX version X.Y.Z.W maps to upstream tag vX.Y.Z. Ignore the stale
# %LOCALAPPDATA%\PowerToys copy: it is not the app that supplies the installed host.
function Get-LocalPowerToysRef([string]$url) {
    $exe = Join-Path $env:ProgramFiles 'PowerToys\PowerToys.exe'
    $version = ''
    if (Test-Path -LiteralPath $exe) {
        $version = (Get-Item -LiteralPath $exe).VersionInfo.FileVersion
    } else {
        $app = Get-AppxPackage -Name 'Microsoft.PowerToys' -ErrorAction SilentlyContinue | Select-Object -First 1
        if ($app) { $version = $app.Version.ToString() }
    }
    $parts = $version -split '\.'
    if ($parts.Count -lt 3) { return $null }
    $ref = "v$($parts[0]).$($parts[1]).$($parts[2])"
    git ls-remote --exit-code --tags $url ("refs/tags/{0}" -f $ref) *> $null
    if ($LASTEXITCODE) { return $null }
    return $ref
}

$powerToysUrl = 'https://github.com/microsoft/PowerToys.git'
$powerToysRef = Get-LocalPowerToysRef $powerToysUrl
if (-not $powerToysRef) { 'warn     PowerToys release tag unresolved; PowerToys vendor tracks main' }

# Add a repo here when agents start consulting another upstream source. Keep the path list
# narrow: a whole PowerToys cmdpal module checkout is large and mostly unused.
$repos = @(
    [pscustomobject]@{
        Name  = 'PowerToys'
        Url   = $powerToysUrl
        Ref   = $powerToysRef
        Paths = @(
            'src/modules/cmdpal/extensionsdk/Microsoft.CommandPalette.Extensions'
            'src/modules/cmdpal/extensionsdk/Microsoft.CommandPalette.Extensions.Toolkit'
            'src/modules/cmdpal/ExtensionTemplate/TemplateCmdPalExtension'
            'src/modules/cmdpal/ext/SamplePagesExtension'
            'src/modules/cmdpal/ext/Microsoft.CmdPal.Ext.Apps'
            'src/modules/cmdpal/Microsoft.CmdPal.Common'
            'src/modules/cmdpal/Microsoft.CmdPal.UI'
            'src/modules/cmdpal/Microsoft.CmdPal.UI.ViewModels'
        )
    }
)

function Assert-Git([string]$what) {
    if ($LASTEXITCODE) { throw "$what failed (exit $LASTEXITCODE)" }
}

New-Item -ItemType Directory -Force -Path $vendor | Out-Null

foreach ($repo in $repos) {
    $dir = Join-Path $vendor $repo.Name
    $ref = $repo.Ref
    $present = Test-Path -LiteralPath (Join-Path $dir '.git')

    # Undo the solution pruning at the end of this loop before touching the checkout: a
    # deleted tracked file makes checkout --detach and merge --ff-only fail. This script is
    # the only writer here, so the prune is the sole working-tree change to discard.
    if ($present) {
        git -C $dir checkout -- .
        Assert-Git "restore $($repo.Name)"
    }

    if ($present) {
        if (-not $Update) {
            "present  $($repo.Name) -> $dir (use -Update to refresh)"
        } elseif ($ref) {
            "updating $($repo.Name) -> $ref (local PowerToys release)"
            git -C $dir fetch --depth 1 origin ("refs/tags/{0}:refs/tags/{0}" -f $ref)
            Assert-Git "fetch $($repo.Name) $ref"
            git -C $dir checkout --detach $ref
            Assert-Git "checkout $($repo.Name) $ref"
        } else {
            "updating $($repo.Name) -> main"
            git -C $dir fetch --depth 1 origin HEAD
            Assert-Git "fetch $($repo.Name)"
            git -C $dir merge --ff-only FETCH_HEAD
            Assert-Git "merge $($repo.Name)"
        }
    } else {
        if (Test-Path -LiteralPath $dir) { throw "$dir exists but is not a git checkout; remove it first" }
        "cloning  $($repo.Name) -> $dir $(if ($ref) { "at $ref" } else { '' })"
        if ($ref) {
            git -C $vendor clone --filter=blob:none --sparse --depth 1 --branch $ref $repo.Url $repo.Name
        } else {
            git -C $vendor clone --filter=blob:none --sparse --depth 1 $repo.Url $repo.Name
        }
        Assert-Git "clone $($repo.Name)"
    }

    # Re-assert the path list on every run: the spec may have grown since the last init.
    git -C $dir sparse-checkout set --cone @($repo.Paths)
    Assert-Git "sparse-checkout set $($repo.Name)"
    "paths    $($repo.Name): $((git -C $dir sparse-checkout list) -join ' | ')"
    $head = (git -C $dir rev-parse --short HEAD)
    "ref      $($repo.Name): $head $(if ($ref) { "at $ref" } else { 'at main' })"

    # csharp-ls and IDEs load the first solution they find anywhere under the workspace, and
    # upstream solutions reference projects this checkout does not materialize, so PowerToys'
    # own would win over UnityExtension.slnx and answer nothing. Reference source is never
    # opened as a project, so drop them. Restored at the top of this loop before any update.
    $solutions = @(Get-ChildItem -LiteralPath $dir -Recurse -File -Force |
        Where-Object { $_.Extension -in '.sln', '.slnx', '.slnf' })
    $solutions | Remove-Item -Force
    "pruned   $($repo.Name): $($solutions.Count) solution file(s)"

    # Build output left by anyone building inside the checkout: ignored, so git reports it as
    # stale by definition, and it carries project.assets.json plus generated .editorconfigs
    # naming projects this checkout does not materialize. Enumerated by status and deleted by
    # clean so a tracked path can never be caught; clean takes no cross-directory wildcards.
    $stale = @(git -C $dir status --porcelain --ignored=matching --untracked-files=all |
        Where-Object { $_ -match '^!! .*[\\/](obj|bin)/$' } |
        ForEach-Object { $_.Substring(3).TrimEnd('/') })
    if ($stale.Count) {
        git -C $dir clean -xdfq -- @stale
        Assert-Git "clean $($repo.Name)"
    }
    "cleaned  $($repo.Name): $($stale.Count) build output dir(s)"
}
