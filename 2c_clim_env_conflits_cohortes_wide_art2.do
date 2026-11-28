/*==============================================================================
  2b_clim_env_conflits_art2_corrige.do

  CORRECTION ARTICLE 2 (version corrigée) par rapport à
  2b_clim_env_conflits_cohortes_wide_art2.do
  ------------------------------------------------------------------------------
  La version précédente construisait des anomalies climatiques pour SIX cohortes
  potentielles de migration (2014 à 2019), en écho à une définition de "mig" sur
  une fenêtre de 5 ans (2014-2019). Le statut migratoire de l'article a été
  recentré (cf. 1_variables_kenya2019_art2_corrige.do) sur une fenêtre d'UN AN :
  comté de résidence en août 2018 (P20) vs comté de résidence au recensement
  d'août 2019 (COUNTY). Il n'existe donc plus qu'UNE seule cohorte potentielle
  de migration pertinente, et une seule année d'exposition climatique :

      Migration potentielle : année de référence Y = 2018 (les migrations
      couvertes par P20 se sont produites entre août 2018 et août 2019)
      Exposition climatique  : E = Y - 1 = 2017
        ("l'année précédant la migration")

  Ce fichier ne boucle donc plus que sur cette cohorte unique et produit des
  variables aux noms GÉNÉRIQUES (sans suffixe d'année de cohorte), pour éviter
  toute ambiguïté dans les fichiers 3 (fusion) et 5 (modèles) :

      precipjmoy_z5   precipjmoy_z10   precipjmoy_z30
      nbjprecip_z5    nbjprecip_z10    nbjprecip_z30
      tempmoy_z5      tempmoy_z10      tempmoy_z30
      ndvi_z5         ndvi_z10         ndvi_z30
      totprecip_z5    totprecip_z10    totprecip_z30
      precipmoy_z5    precipmoy_z10    precipmoy_z30
      conflict_z10

  CONVENTION (inchangée)
  -----------------------
      Z_j^(h) = [ X_{j,2017} - moyenne(X_{j, 2017-h : 2016}) ] / SD(X_{j, 2017-h : 2016})

  Pour le conflit pastoral létal (ACLED), l'horizon reste fixé à 10 ans
  (référence 2007-2016), car la couverture ACLED pour l'Afrique de l'Est ne
  débute qu'en 1997 : un horizon de 30 ans n'est pas calculable pour le conflit
  sur la période disponible (cf. méthodologie de l'article).

  Si des analyses de sensibilité sur l'année d'exposition sont un jour
  souhaitées (par ex. tester E=2013 ou E=2015 comme dans les versions
  exploratoires du fichier 5), on pourra revenir à une boucle multi-cohortes ;
  ce n'est pas nécessaire pour l'analyse principale de l'article, qui porte sur
  une population migrante définie sur une fenêtre d'un an unique.
==============================================================================*/


clear all
set more off

capture log close
log using "2b_clim_env_conflits_art2_corrige.log", replace text


/*------------------------------------------------------------------------------
  0. Paramètres
------------------------------------------------------------------------------*/

local source ///
    "$ddata\Base_clim_ndvi_conflits.dta"

local vars_clim ///
    totprecip precipmoy precipjmoy nbjprecip tempmoy ndvi

* Conflits ACLED : nom dans la base source -> nom court utilisé pour les z-scores
* ADAPTER les deux derniers noms à votre base (describe)
* Conflits ACLED : nom dans la base source -> nom court utilisé pour les z-scores
local conf_src   conflict_armed_ev  conflict_pastoral_ev  conflict_pastoral_lethal_ev
local conf_short conflict_arm       conflict_past         conflict


local horizons_clim ///
    5 10 30

* Année de référence de la cohorte migratoire unique (P20 = résidence août 2018)
local Y = 2018
* Année réelle d'exposition climatique = année précédant la migration
local E = `Y' - 1


/*------------------------------------------------------------------------------
  1. Vérifications de la base source
------------------------------------------------------------------------------*/

use "`source'", clear

rename county county_merge

* Une observation doit correspondre à un comté-année
isid county_merge year

tab year

* Vérification des 47 comtés
preserve
    keep county_merge
    duplicates drop
    count
    assert _N == 47
restore


/*------------------------------------------------------------------------------
  2. Valeurs climatiques observées pendant l'année d'exposition E = 2017
------------------------------------------------------------------------------*/

display " "
display "============================================================="
display " Cohorte migratoire unique : `Y' (fenêtre P20 aout 2018 - COUNTY aout 2019)"
display " Année d'exposition climatique : `E'"
display "============================================================="

use "`source'", clear

rename county county_merge

keep if year == `E'

keep county_merge ///
     `vars_clim' ///
     `conf_src' 

isid county_merge

count
assert _N == 47

foreach v of local vars_clim {

    rename `v' `v'_E
}

local k = 0
foreach v of local conf_src {
    local ++k
    local s : word `k' of `conf_short'
    rename `v' `s'_E
}

tempfile cohorte
save `cohorte', replace


/*==============================================================================
  3. Statistiques historiques climatiques : horizons 5, 10 et 30 ans
==============================================================================*/

local all_zvars ""

foreach h of local horizons_clim {

    local y_lo = `E' - `h'
    local y_hi = `E' - 1

    display " "
    display "Horizon `h'"
    display "Exposition : `E'"
    display "Référence historique : `y_lo' - `y_hi'"


    use "`source'", clear

    rename county county_merge

    keep if inrange(year, `y_lo', `y_hi')


    /*----------------------------------------------------------------------
      Vérification de la fenêtre temporelle
    ----------------------------------------------------------------------*/

    isid county_merge year

    bysort county_merge: gen n_years = _N

    assert n_years == `h'

    drop n_years


    foreach v of local vars_clim {

        bysort county_merge: egen n_`v' = count(`v')

        assert n_`v' == `h'

        drop n_`v'
    }


    /*----------------------------------------------------------------------
      Construction automatique des listes pour collapse
    ----------------------------------------------------------------------*/

    local meanlist ""
    local sdlist   ""

    foreach v of local vars_clim {

        local meanlist ///
            "`meanlist' mean_`v'=`v'"

        local sdlist ///
            "`sdlist' sd_`v'=`v'"
    }


    /*----------------------------------------------------------------------
      Moyenne et écart-type historiques par comté
    ----------------------------------------------------------------------*/

    collapse ///
        (mean) `meanlist' ///
        (sd)   `sdlist', ///
        by(county_merge)


    foreach v of local vars_clim {

        rename mean_`v' `v'_mean`h'

        rename sd_`v'   `v'_sd`h'
    }


    tempfile stats_h
    save `stats_h', replace


    use `cohorte', clear

    merge 1:1 county_merge using `stats_h', ///
        assert(3) nogen

    save `cohorte', replace
}


/*==============================================================================
  4. Conflit pastoral létal : anomalie à horizon 10 ans
==============================================================================*/

/*==============================================================================
  4. Conflits (létaux pastoraux, tous conflits, pastoraux) : horizon 10 ans
==============================================================================*/

local c_lo = `E' - 10
local c_hi = `E' - 1

display " "
display "Conflits - Exposition : `E' - Référence : `c_lo' - `c_hi'"

use "`source'", clear
rename county county_merge
keep if inrange(year, `c_lo', `c_hi')

isid county_merge year
bysort county_merge: gen n_years = _N
assert n_years == 10
drop n_years

local meanlist ""
local sdlist   ""
local k = 0
foreach v of local conf_src {
    local ++k
    local s : word `k' of `conf_short'

    bysort county_merge: egen n_`s' = count(`v')
    assert n_`s' == 10
    drop n_`s'

    local meanlist "`meanlist' `s'_mean10=`v'"
    local sdlist   "`sdlist' `s'_sd10=`v'"
}

collapse (mean) `meanlist' (sd) `sdlist', by(county_merge)

tempfile stats_conflict
save `stats_conflict', replace

use `cohorte', clear
merge 1:1 county_merge using `stats_conflict', assert(3) nogen


/*==============================================================================
  5. Calcul des z-scores (noms génériques, cohorte unique)
==============================================================================*/

/*--------------------------------------------------------------------------
  Climat — CONVENTION RÉVISÉE
  Z_j^(h)  = [X_j,2017 - moyenne_h(X_j)] / SD_30(X_j)     (principal, h = 5, 10, 30)
  Z_j^(h)o = [X_j,2017 - moyenne_h(X_j)] / SD_h(X_j)      (robustesse : ancienne définition)
--------------------------------------------------------------------------*/

foreach v of local vars_clim {
    foreach h of local horizons_clim {
        gen double `v'_z`h' = (`v'_E - `v'_mean`h') / `v'_sd30 if `v'_sd30 > 0
        label var `v'_z`h' "Anomalie `v', expo. `E', norme `h' ans (SD 30 ans)"
        local all_zvars "`all_zvars' `v'_z`h'"
        if `h' < 30 {
            gen double `v'_z`h'o = (`v'_E - `v'_mean`h') / `v'_sd`h' if `v'_sd`h' > 0
            label var `v'_z`h'o "Anomalie `v', expo. `E', norme `h' ans (SD propre)"
            local all_zvars "`all_zvars' `v'_z`h'o"
        }
    }
}

* Diagnostic : instabilité des SD courtes (rapport SD_h / SD_30) et effet du changement
foreach v in precipjmoy nbjprecip tempmoy ndvi {
    gen double r5  = `v'_sd5  / `v'_sd30
    gen double r10 = `v'_sd10 / `v'_sd30
    display as result _n "--- `v' : SD5/SD30 et SD10/SD30 ---"
    summarize r5 r10
    pwcorr `v'_z5 `v'_z5o `v'_z10 `v'_z10o `v'_z30
    drop r5 r10
}


/*--------------------------------------------------------------------------
  Conflits : trois anomalies
  Un comté sans aucun événement sur 2007-2017 (SD = 0 et valeur 2017 = moyenne)
  n'a pas d'anomalie : z = 0 au lieu d'une valeur manquante.
--------------------------------------------------------------------------*/

foreach s of local conf_short {

    gen `s'_z10 = (`s'_E - `s'_mean10) / `s'_sd10 if `s'_sd10 > 0
    replace `s'_z10 = 0 if `s'_sd10 == 0 & `s'_E == `s'_mean10

    count if `s'_sd10 == 0
    display "`s' : " r(N) " comté(s) sans variation sur 2007-2016"

    local all_zvars "`all_zvars' `s'_z10"
}

label var conflict_z10      "Anomalie conflits pastoraux létaux, exposition `E', horizon 10 ans"
label var conflict_arm_z10  "Anomalie conflits armés, exposition `E', horizon 10 ans"
label var conflict_past_z10 "Anomalie conflits pastoraux, exposition `E', horizon 10 ans"

pwcorr conflict_z10 conflict_past_z10 conflict_arm_z10


/*==============================================================================
  6. Base finale (une ligne par comté)
==============================================================================*/

keep county_merge `all_zvars'

isid county_merge

sort county_merge

count

assert _N == 47

order county_merge, first


/*------------------------------------------------------------------------------
  Vérification des variables créées
------------------------------------------------------------------------------*/

describe

summarize precipjmoy_z5 precipjmoy_z5o precipjmoy_z10 precipjmoy_z10o precipjmoy_z30 ///
          nbjprecip_z5  nbjprecip_z5o  nbjprecip_z10  nbjprecip_z10o  nbjprecip_z30  ///
          tempmoy_z5    tempmoy_z5o    tempmoy_z10    tempmoy_z10o    tempmoy_z30    ///
          ndvi_z5       ndvi_z5o       ndvi_z10       ndvi_z10o       ndvi_z30       ///
          conflict_z10 conflict_arm_z10 conflict_past_z10


/*------------------------------------------------------------------------------
  Vérification des valeurs manquantes

  ATTENTION :
  Pour le conflit, un SD historique égal à zéro produit volontairement
  un z-score manquant avec la formule retenue. On ne remplace rien ici.
------------------------------------------------------------------------------*/

misstable summarize `all_zvars'


/*==============================================================================
  7. Vérification manuelle : Nairobi
==============================================================================*/

quietly summarize precipjmoy_z30 ///
    if county_merge == "Nairobi", meanonly

scalar z_stocke = r(mean)


preserve

    use "`source'", clear

    keep if county == "Nairobi"


    * Moyenne et SD historiques : (E-30) - (E-1)
    summarize precipjmoy ///
        if inrange(year,`=`E'-30',`=`E'-1')

    scalar mean_hist = r(mean)
    scalar sd_hist   = r(sd)


    * Valeur réelle d'exposition : E = 2017
    summarize precipjmoy ///
        if year == `E', meanonly

    scalar valE = r(mean)


    * Z-score manuel
    scalar z_manual = ///
        (valE - mean_hist) / sd_hist


    display "--------------------------------------------------"
    display "Vérification Nairobi"
    display "Année d'exposition       : `E'"
    display "Valeur `E'               : " valE
    display "Moyenne historique       : " mean_hist
    display "SD historique            : " sd_hist
    display "Z-score manuel           : " z_manual
    display "Z-score stocké           : " z_stocke
    display "Différence               : " z_manual-z_stocke
    display "--------------------------------------------------"

restore


/*==============================================================================
  8. Sauvegarde
==============================================================================*/

save ///
    "$ddata\Base_anomalies_2017_kenya.dta", ///
    replace


/*==============================================================================
  9. Base carte (identique à la base finale : cohorte unique = carte 2019)
==============================================================================*/

save ///
    "$ddata\Base_anomalies_carte_2019.dta", ///
    replace


log close
