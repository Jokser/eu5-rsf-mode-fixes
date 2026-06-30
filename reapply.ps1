# ============================================================================
#  RSF mod - re-apply all custom changes
#  Run this in PowerShell after the mod or game updates (which overwrite edits).
#  Safe to run repeatedly: every step is idempotent (already-applied = no-op).
# ============================================================================

# --- CONFIG: update this if the workshop path ever changes -------------------
$mod  = "c:\Program Files (x86)\Steam\steamapps\workshop\content\3450310\3608237308"
# ----------------------------------------------------------------------------

$ErrorActionPreference = 'Stop'
$here = Split-Path -Parent $MyInvocation.MyCommand.Definition

function Has-Bom([string]$p) {
    $b = [System.IO.File]::ReadAllBytes($p)
    return ($b.Length -ge 3 -and $b[0] -eq 0xEF -and $b[1] -eq 0xBB -and $b[2] -eq 0xBF)
}
function Get-Text([string]$p) {
    return [System.IO.File]::ReadAllText($p, (New-Object System.Text.UTF8Encoding($false)))
}
function Set-Text([string]$p, [string]$t, [bool]$bom) {
    [System.IO.File]::WriteAllText($p, $t, (New-Object System.Text.UTF8Encoding($bom)))
}

if (-not (Test-Path $mod)) { Write-Host "MOD PATH NOT FOUND: $mod" -ForegroundColor Red; exit 1 }
Write-Host "RSF re-apply -> $mod`n" -ForegroundColor Cyan

# ============================================================================
# 1. Standalone files (full copies - these files are entirely ours)
# ============================================================================
$std = @(
    @{ n='independence_movement.txt';                  r='in_game\common\international_organizations\independence_movement.txt' },
    @{ n='international_organizations_RSF_l_english.yml'; r='main_menu\localization\english\international_organizations_RSF_l_english.yml' },
    @{ n='dynasties_boyars_RSF_l_english.yml';         r='main_menu\localization\english\dynasties_boyars_RSF_l_english.yml' },
    @{ n='RSF_lithuania_units.txt';                    r='in_game\common\unit_types\RSF_lithuania_units.txt' },
    @{ n='000_RSF_lithuania_levies.txt';               r='in_game\common\levies\000_RSF_lithuania_levies.txt' },
    @{ n='units_RSF_l_english.yml';                    r='main_menu\localization\english\units_RSF_l_english.yml' },
    @{ n='enforce_religion.txt';                       r='in_game\common\country_interactions\enforce_religion.txt' }
)
foreach ($f in $std) {
    Copy-Item (Join-Path $here "files\$($f.n)") (Join-Path $mod $f.r) -Force
    Write-Host "[1] copied $($f.n)"
}

# ============================================================================
# 2. Baltic disease-resistance advance (+ loc) - append if missing
# ============================================================================
$adv = "$mod\in_game\common\advances\RSF_advances.txt"
$t = Get-Text $adv
if ($t -notmatch 'baltic_hardiness_advance') {
    $block = "`r`n" +
"baltic_hardiness_advance = { # Baltic disease resistance (mirrors the nomads' Nomadic Legacy)`r`n" +
"`tage = age_1_traditions`r`n" +
"`trequires = agriculture_advance`r`n" +
"`ticon = alchemy_advance`r`n`r`n" +
"`tpotential = {`r`n" +
"`t`tculture = { has_culture_group = culture_group:baltic_group }`r`n" +
"`t`tNOT = { culture = culture:german_baltic } # exclude the German colonists`r`n" +
"`t}`r`n`r`n" +
"`trural_disease_resistance = 0.25`r`n" +
"}`r`n"
    Set-Text $adv ($t + $block) (Has-Bom $adv)
    Write-Host "[2] appended baltic_hardiness_advance"
} else { Write-Host "[2] baltic advance present (skip)" }

# Steppe-horde colonization block: TRY_INJECT a potential into the base 'colonies' advance
$t = Get-Text $adv
if ($t -notmatch 'TRY_INJECT:colonies') {
    $block = "`r`n`r`nTRY_INJECT:colonies = { # Steppe Hordes - deprecate settler-colonization (sole grant of can_colonize)`r`n" +
"`tpotential = {`r`n`t`tNOT = { government_type = government_type:steppe_horde }`r`n`t}`r`n}`r`n"
    Set-Text $adv ($t.TrimEnd() + $block) (Has-Bom $adv)
    Write-Host "[2] appended TRY_INJECT:colonies (no steppe-horde colonization)"
} else { Write-Host "[2] horde colonization block present (skip)" }

$advloc = "$mod\main_menu\localization\english\advances_RSF_l_english.yml"
$t = Get-Text $advloc
if ($t -notmatch 'baltic_hardiness_advance') {
    $loc = "`r`n # Baltic`r`n" +
' baltic_hardiness_advance: "Baltic Hardiness"' + "`r`n" +
' baltic_hardiness_advance_desc: "Generations spent in the deep forests, marshes and lakelands of the Baltic shore have hardened our people against the plagues and fevers that ravage their neighbours."' + "`r`n"
    Set-Text $advloc ($t + $loc) (Has-Bom $advloc)
    Write-Host "[2] appended baltic advance localization"
} else { Write-Host "[2] baltic advance loc present (skip)" }

# LIT crusade-era advances (append snippet if missing)
$t = Get-Text $adv
if ($t -notmatch 'lit_the_wildnis') {
    $snip = (Get-Content (Join-Path $here "files\lit_advances.txt") -Raw)
    Set-Text $adv ($t.TrimEnd() + "`r`n" + $snip.TrimEnd() + "`r`n") (Has-Bom $adv)
    Write-Host "[2] appended LIT crusade advances"
} else { Write-Host "[2] LIT advances present (skip)" }

# LIT advance localization
$t = Get-Text $advloc
if ($t -notmatch 'lit_the_wildnis') {
    $loc = "`r`n # Lithuanian crusade-era military`r`n" +
' lit_the_wildnis: "The Wildnis"' + "`r`n" +
' lit_the_wildnis_desc: "The depopulated belt of primeval forest, swamp and river that guards the Lithuanian heartland is a fortress in itself. Crusader armies can campaign only in deep winter or high summer, and even then they starve, freeze and bog down far from home."' + "`r`n" +
' lit_hardened_warriors: "Hardened Warriors"' + "`r`n" +
' lit_hardened_warriors_desc: "Raised to the saddle and the spear in a land under perpetual holy war, the warriors of the pagan war-host meet the Order''s knights with ferocious resolve."' + "`r`n" +
' unlock_lithuanian_cavalry_advance: "Lithuanian Light Cavalry"' + "`r`n" +
' unlock_lithuanian_cavalry_advance_desc: "Our boyars and their retainers ride to war as swift light horse, masters of the raid and the feigned retreat. Lithuanian noble levies are raised as light cavalry rather than as armoured knights."' + "`r`n"
    Set-Text $advloc ($t + $loc) (Has-Bom $advloc)
    Write-Host "[2] appended LIT advance localization"
} else { Write-Host "[2] LIT advance loc present (skip)" }

# ============================================================================
# 3. Succession: all Russian/Ruthenian monarchies -> partition_inheritance
#    (block-scoped; leaves republics & all non-Russian states untouched)
# ============================================================================
$cty = "$mod\main_menu\setup\start\10_countries.txt"
$bom = Has-Bom $cty
$t = Get-Text $cty
$script:susChanged = 0
$rx = [regex]'(?ms)^\t([A-Z]{3}) = \{.*?^\t\}'
$new = $rx.Replace($t, {
    param($m)
    $b = $m.Value
    if ($b -notmatch 'include = "(russian_principality|ruthenian_principality|limited_russian|west_russian)') { return $b }
    if ($b -match 'cognatic_primogeniture') {
        $script:susChanged++
        return ($b -replace 'cognatic_primogeniture','partition_inheritance')
    }
    # Ruthenian-template blocks that rely on the template default (no explicit law): add partition
    if (($b -match 'ruthenian_principality') -and ($b -notmatch 'heir_selection') -and ($b -match '(?m)^\t\tgovernment = \{')) {
        $script:susChanged++
        return ($b -replace '(?m)^(\t\tgovernment = \{)', "`$1`r`n`t`t`their_selection = partition_inheritance")
    }
    return $b
})
if ($script:susChanged -gt 0) { Set-Text $cty $new $bom; Write-Host "[3] succession: set partition on $($script:susChanged) Russian block(s)" }
else { Write-Host "[3] succession already applied (skip)" }

# ============================================================================
# 3b. Lithuania setup: lower starting war exhaustion 5 -> 2 (eases the opening crusade)
# ============================================================================
$t = Get-Text $cty
$ch = $false
$rxWE = [regex]'(currency_data = \{\s*\r?\n\s*war_exhaustion = )5(\s*\r?\n\s*\}\s*\r?\n\s*\}\s*\r?\n\s*SXM = \{)'
if ($rxWE.IsMatch($t)) { $t = $rxWE.Replace($t, "`${1}2`$2", 1); $ch = $true; Write-Host "[3b] LIT war exhaustion -> 2" }
if ($ch) { Set-Text $cty $t (Has-Bom $cty) } else { Write-Host "[3b] LIT war exhaustion already 2 (skip)" }

# ============================================================================
# 3c. Lithuania: pre-built sergeantry in Vilnius (engine raises a small starting army)
# ============================================================================
$bld = "$mod\main_menu\setup\start\07_cities_and_buildings.txt"
$t = Get-Text $bld
if ($t -notmatch 'sergeantry[^\r\n]*tag = LIT[^\r\n]*vilnius') {
    $rxS = [regex]'(sergeantry\s*= \{ tag = FRA level = 1 location = paris \} #Sergeants at arms\r?\n)'
    if ($rxS.IsMatch($t)) {
        $t = $rxS.Replace($t, "`$1`tsergeantry`t= { tag = LIT level = 1 location = vilnius } #Sergeants at arms - the Grand Duke's retinue at Vilnius`r`n", 1)
        Set-Text $bld $t (Has-Bom $bld)
        Write-Host "[3c] LIT sergeantry added to Vilnius"
    } else { Write-Host "[3c] FRA sergeantry anchor missing - check 07_cities_and_buildings.txt (SKIP)" }
} else { Write-Host "[3c] LIT sergeantry present (skip)" }

# ============================================================================
# 4. Character file patches (05_characters.txt)
# ============================================================================
$chr = "$mod\main_menu\setup\start\05_characters.txt"
$bom = Has-Bom $chr
$t = Get-Text $chr
$nl = if ($t -match "`r`n") { "`r`n" } else { "`n" }
$changed = $false

# ---- 4a. Lithuanian rulers: skills + traits (anchored on ORIGINAL adjacency;
#          no-op once applied because the adjacency no longer matches) ----
# NOTE: anchors are CONTIGUOUS (no [\s\S]*? wildcards) so they cannot leak
# across character blocks, and they naturally no-op once applied (the
# religion->birth_date adjacency is broken by the inserted lines).
$litPatches = @(
    # Gediminas: 3 traits after his existing skills
    @{ find = '(adm = 90 dip = 78 mil = 89)(\s*\r?\n\s*birth_date = 1275\.1\.1)';
       repl = "`$1`r`n`t`truler_trait = tolerant`r`n`t`truler_trait = silver_tongue`r`n`t`thealth_trait = healthy`$2" },
    # Algirdas: skills + traits
    @{ find = '(name = name_algirdas \}\s*\r?\n\s*culture = aukstaitian\s*\r?\n\s*religion = romuva)(\s*\r?\n\s*birth_date = 1296\.1\.1)';
       repl = "`$1`r`n`t`tadm = 82 dip = 84 mil = 86`r`n`t`truler_trait = conqueror`r`n`t`truler_trait = tactical_genius`r`n`t`thealth_trait = healthy`$2" },
    # Kestutis: skills + traits
    @{ find = '(name = name_kestutis \}\s*\r?\n\s*culture = aukstaitian\s*\r?\n\s*religion = romuva)(\s*\r?\n\s*birth_date = 1297\.1\.1)';
       repl = "`$1`r`n`t`tadm = 58 dip = 70 mil = 90`r`n`t`truler_trait = bold_fighter`r`n`t`truler_trait = just`r`n`t`thealth_trait = healthy`$2" },
    # Karijotas (Novogrudok): skills
    @{ find = '(name = name_karijotas \}\s*\r?\n\s*last_name = \{ name = name_michael \}\s*\r?\n\s*culture = aukstaitian\s*\r?\n\s*religion = romuva)(\s*\r?\n\s*birth_date = 1305)';
       repl = "`$1`r`n`t`tadm = 54 dip = 66 mil = 55`$2" },
    # Narimantas (Polotsk): skills
    @{ find = '(name = name_narimantas \}\s*\r?\n\s*last_name = \{ name = name_gleb \}\s*\r?\n\s*culture = aukstaitian\s*\r?\n\s*religion = orthodox)(\s*\r?\n\s*birth_date = 1300\.1\.1)';
       repl = "`$1`r`n`t`tadm = 55 dip = 58 mil = 72`$2" },
    # Liubartas (Volhynia): skills
    @{ find = '(name = name_liubartas \}\s*\r?\n\s*culture = aukstaitian\s*\r?\n\s*religion = orthodox)(\s*\r?\n\s*birth_date = 1308\.1\.1)';
       repl = "`$1`r`n`t`tadm = 52 dip = 56 mil = 70`$2" }
)
$litCount = 0
foreach ($p in $litPatches) {
    $r = [regex]::new($p.find)
    if ($r.IsMatch($t)) { $t = $r.Replace($t, $p.repl, 1); $litCount++; $changed = $true }
}
Write-Host "[4a] Lithuanian ruler patches applied: $litCount (of $($litPatches.Count); rest already present)"

# ---- 4b. Ruler spouses + children for YRV/GLM/KCH/NSL/SMO/KIE ----
if ($t -notmatch 'yrv_agrafena_ivanovna') {
    # add spouse line to each ruler (anchored on the ruler ID, inserted before
    # the ruler's OWN tag line; non-greedy so the match stays inside the block)
    $spouseAdds = @(
        @{ id='yrv_yaroslav_ivanovich_rurikovich';     tag='YRV'; s='yrv_agrafena_ivanovna' },
        @{ id='glm_ivan_fyodorovich_rurikovich';        tag='GLM'; s='glm_darya_ivanovna' },
        @{ id='kch_panteleimon_mstislavich_rurikovich'; tag='KCH'; s='kch_vasilisa_kachanova' },
        @{ id='nsl_semyon_alexandrovich_rurikovich';    tag='NSL'; s='nsl_anastasia_semyonovna' },
        @{ id='smo_ivan_alexandrovich_rurikovich';      tag='SMO'; s='smo_elena_ivanovna' },
        @{ id='kie_teodoras_ivanovich_rurikovich';      tag='KIE'; s='kie_mariya_fiodorovna' }
    )
    foreach ($a in $spouseAdds) {
        $pat = '(' + [regex]::Escape($a.id) + ' = \{[\s\S]*?)(\r?\n\s*tag = ' + $a.tag + '\b)'
        $t = [regex]::new($pat).Replace($t, ("`$1`r`n`t`tspouse = " + $a.s + "`$2"), 1)
    }
    # KCH existing son: add mother (contiguous, unique on the author file)
    $t = [regex]::new('(father = kch_panteleimon_mstislavich_rurikovich)(\s*\r?\n\s*dynasty = rurikovich_dynasty)').Replace($t, "`$1`r`n`t`tmother = kch_vasilisa_kachanova`$2", 1)
    # insert the wife + children blocks before the final character_db brace
    $rulerFams = Get-Content (Join-Path $here "data\ruler_families.txt") -Raw
    $rulerFams = $rulerFams -replace "`r?`n", $nl
    $pos = $t.LastIndexOf("}")
    $t = $t.Substring(0,$pos) + $nl + $rulerFams + $t.Substring($pos)
    $changed = $true
    Write-Host "[4b] ruler spouses/children restored"
} else { Write-Host "[4b] ruler spouses/children present (skip)" }

# ---- 4c. Boyar families for every defined dynasty (144 characters) ----
if ($t -notmatch '===== Boyar / noble families \(RSF\)') {
    $male = 'name_boris','name_john','name_michael','name_andrew','name_basil','name_gleb','name_oleg','name_roman','name_george','name_daniel','name_simeon','name_peter','name_alexander','name_yaroslav','name_demetrius','name_constantine','name_vladislav','name_rostislav','name_mstislav','name_svyatoslav'
    $female = 'name_anna','name_mary','name_helen','name_olga','name_sophia','name_vasilisa','name_tatiana','name_daria','name_anastasia','name_irene','name_xenia','name_agatha','name_elizabeth','name_martha','name_catherine','name_theodora','name_alexandra','name_agrippina'
    $maleLIT = 'name_michael','name_alexander','name_john','name_peter'
    $femaleLIT = 'name_helen','name_mary','name_anastasia','name_sophia'
    # NOTE: families with documented, real members live in data/boyar_real.txt
    # (inserted verbatim below). The generator only fills the rest with plausible
    # households so every dynasty still has a marriage pool.
    $families = @(
        @{tag='MOS';dyn='morozov';cul='muscovite';rel='orthodox';home='moscow'},
        @{tag='TVE';dyn='shetnev';cul='muscovite';rel='orthodox';home='tver'},
        @{tag='TVE';dyn='martemyanovich';cul='muscovite';rel='orthodox';home='tver'},
        @{tag='NOV';dyn='varfolomeevich';cul='novgorodian';rel='orthodox';home='novgorod'},
        @{tag='NOV';dyn='akhmyl';cul='novgorodian';rel='orthodox';home='novgorod'},
        @{tag='RYA';dyn='shilovsky';cul='ryazanian';rel='orthodox';home='ryazan'},
        @{tag='RYA';dyn='rostovtsev';cul='ryazanian';rel='orthodox';home='ryazan'},
        @{tag='RYA';dyn='olgov';cul='ryazanian';rel='orthodox';home='ryazan'},
        @{tag='SMO';dyn='zhiroslavsky';cul='smolenskian_culture';rel='orthodox';home='smolensk'},
        @{tag='SMO';dyn='korovin';cul='smolenskian_culture';rel='orthodox';home='smolensk'},
        @{tag='SMO';dyn='vsevolodov';cul='smolenskian_culture';rel='orthodox';home='smolensk'},
        @{tag='VLR';dyn='borisokov';cul='muscovite';rel='orthodox';home='vladimir'},
        @{tag='VLR';dyn='simeonov';cul='muscovite';rel='orthodox';home='vladimir'},
        @{tag='SZL';dyn='volkov';cul='muscovite';rel='orthodox';home='suzdal'},
        @{tag='SZL';dyn='zimin';cul='muscovite';rel='orthodox';home='suzdal'},
        @{tag='YAR';dyn='ushakov';cul='muscovite';rel='orthodox';home='yaroslavl'},
        @{tag='YAR';dyn='knyazev';cul='muscovite';rel='orthodox';home='yaroslavl'},
        @{tag='BRY';dyn='zverev';cul='severian';rel='orthodox';home='bryansk'},
        @{tag='BRY';dyn='kravtsov';cul='severian';rel='orthodox';home='bryansk'},
        @{tag='CHR';dyn='gorizontov';cul='severian';rel='orthodox';home='chernihiv'},
        @{tag='CHR';dyn='korzh';cul='severian';rel='orthodox';home='chernihiv'},
        @{tag='KIE';dyn='pyatnitsky';cul='ruthenian';rel='orthodox';home='kyiv'},
        @{tag='KIE';dyn='vyshhorodsky';cul='ruthenian';rel='orthodox';home='kyiv'},
        @{tag='VOL';dyn='ostrozky';cul='volhynian_culture';rel='orthodox';home='ostroh'},
        @{tag='VOL';dyn='lutsky';cul='volhynian_culture';rel='orthodox';home='lutsk'},
        @{tag='HAL';dyn='semenets';cul='halychian_culture';rel='orthodox';home='halych'},
        @{tag='HAL';dyn='volodko';cul='halychian_culture';rel='orthodox';home='halych'},
        @{tag='LIT';dyn='gastold';cul='aukstaitian';rel='romuva';home='vilnius'},
        @{tag='LIT';dyn='mantigird';cul='aukstaitian';rel='romuva';home='vilnius'}
    )
    $L = New-Object System.Collections.Generic.List[string]
    $L.Add(""); $L.Add("`t# ===== Boyar / noble families (RSF) - restored marriage pool & noble class =====")
    $i = 0
    foreach ($f in $families) {
        if ($f.tag -eq 'LIT') { $mp=$maleLIT; $fp=$femaleLIT } else { $mp=$male; $fp=$female }
        $hn=$mp[(2*$i)%$mp.Count]; $sn=$mp[(2*$i+1)%$mp.Count]; $wn=$fp[(2*$i)%$fp.Count]; $dn=$fp[(2*$i+1)%$fp.Count]
        $b="$($f.tag.ToLower())_$($f.dyn)"; $c=$f.cul; $r=$f.rel; $h=$f.home; $d="$($f.dyn)_dynasty"; $tg=$f.tag
        $L.Add("`t$b`_head = {`t#$($f.dyn) boyar family of $h")
        $L.Add("`t`tfirst_name = { name = $hn }"); $L.Add("`t`tculture = $c"); $L.Add("`t`treligion = $r")
        $L.Add("`t`tbirth_date = 1293.1.1"); $L.Add("`t`tbirth = $h"); $L.Add("`t`tdynasty = $d"); $L.Add("`t`tspouse = $b`_wife"); $L.Add("`t`ttag = $tg"); $L.Add("`t}")
        $L.Add("`t$b`_wife = {"); $L.Add("`t`tfirst_name = { name = $wn }"); $L.Add("`t`tculture = $c"); $L.Add("`t`treligion = $r"); $L.Add("`t`tfemale = yes")
        $L.Add("`t`tbirth_date = 1299.1.1"); $L.Add("`t`tbirth = $h"); $L.Add("`t`tspouse = $b`_head"); $L.Add("`t`ttag = $tg"); $L.Add("`t}")
        $L.Add("`t$b`_son = {"); $L.Add("`t`tfirst_name = { name = $sn }"); $L.Add("`t`tculture = $c"); $L.Add("`t`treligion = $r")
        $L.Add("`t`tbirth_date = 1318.1.1"); $L.Add("`t`tbirth = $h"); $L.Add("`t`tfather = $b`_head"); $L.Add("`t`tmother = $b`_wife"); $L.Add("`t`tdynasty = $d"); $L.Add("`t`ttag = $tg"); $L.Add("`t}")
        $L.Add("`t$b`_dau = {"); $L.Add("`t`tfirst_name = { name = $dn }"); $L.Add("`t`tculture = $c"); $L.Add("`t`treligion = $r"); $L.Add("`t`tfemale = yes")
        $L.Add("`t`tbirth_date = 1321.1.1"); $L.Add("`t`tbirth = $h"); $L.Add("`t`tfather = $b`_head"); $L.Add("`t`tmother = $b`_wife"); $L.Add("`t`tdynasty = $d"); $L.Add("`t`ttag = $tg"); $L.Add("`t}")
        $i++
    }
    $block = ($L -join $nl) + $nl
    # append documented real-member families (verbatim)
    $realPath = Join-Path $here "data\boyar_real.txt"
    if (Test-Path $realPath) { $block += (((Get-Content $realPath -Raw) -replace "`r?`n", $nl).TrimEnd() + $nl) }
    $pos = $t.LastIndexOf("}")
    $t = $t.Substring(0,$pos) + $block + $t.Substring($pos)
    $changed = $true
    Write-Host "[4c] boyar families restored ($($families.Count) families, $($families.Count*4) characters)"
} else { Write-Host "[4c] boyar families present (skip)" }

if ($changed) { Set-Text $chr $t $bom; Write-Host "[4] 05_characters.txt written" }

Write-Host "`nDone. Re-launch EU5 to load the restored changes." -ForegroundColor Green
