/*==============================================================================
  4_preparation_descriptifs_art2.do
  PARTIE A — Construction de TOUTES les variables des modèles (Stata et R)
  PARTIE B — Résultats descriptifs du chapitre
==============================================================================*/
clear all
set more off
set linesize 255
capture log close
log using "$doutput\4_preparation_descriptifs_art2.log", replace text

capture which esttab
if _rc ssc install estout
capture which heatplot
if _rc ssc install heatplot
capture which colorpalette
if _rc ssc install palettes
capture findfile lcolrspace.mlib
if _rc ssc install colrspace
capture which coefplot
if _rc ssc install coefplot

use "$ddata\2019_Baseindivanalyse_finale_kenya.dta", clear
keep if inrange(age, 20, 65)

* Repère : une ligne par comté d'origine (pour toutes les statistiques de niveau comté)
egen byte tagc = tag(residence_prev)

/*==============================================================================
  PARTIE A — VARIABLES DES MODÈLES
==============================================================================*/

/*------------------------------------------------------------------------------
  A1. Variables individuelles
------------------------------------------------------------------------------*/
capture drop agegrp3 employment2 female
recode age (20/29 = 1 "20–29") (30/39 = 2 "30–39") (40/49 = 3 "40–49") (50/65 = 4 "50–65"), gen(agegrp3)
recode employment (1 = 1) (2 3 = 2) (4 = 3), gen(employment2)
gen double female = 100*(sex == 2) if !missing(sex)

/*------------------------------------------------------------------------------
  A2. Variables de comté (renommage + standardisation sur les 47 comtés)
------------------------------------------------------------------------------*/
capture confirm variable pauvrete_alim_2015
if _rc clonevar pauvrete_alim_2015 = Pauvrete_alimentaire_2015
rename PIB_2017 pib
rename Densité densite
rename Superficie superficie
gen double pib_h = pib*1000 / (total_pop/0.1)
foreach v in pauvrete_alim_2015 prop_diplomes prop_urbain densite pib_h prop_agri prop_pastoralist {
    quietly summarize `v' if tagc
    capture drop z_`v'
    gen double z_`v' = (`v' - r(mean)) / r(sd)
}

/*------------------------------------------------------------------------------
  A3. Conflits : seule la mesure « conflits armés » est retenue
------------------------------------------------------------------------------*/
lab var conflict_arm_z10 "Armed conflict anomaly (10-year)"

/*
/*------------------------------------------------------------------------------
  A4. Zones : ZAE (4) pour la description, ZAE2 (ASAL / non-ASAL) pour l'analyse
------------------------------------------------------------------------------*/
capture drop zae2_o zae2_d mig_zone2 asal
gen byte zae2_o = 2 if !missing(zoneagroprev)
replace  zae2_o = 1 if inlist(zoneagroprev, 2, 3) | inlist(residence_prev, 2, 3, 5)
gen byte zae2_d = 2 if !missing(zoneagro)
replace  zae2_d = 1 if inlist(zoneagro, 2, 3) | inlist(COUNTY, 2, 3, 5)
lab def zae2 1 "ASAL" 2 "Non-ASAL", replace
lab val zae2_o zae2
lab val zae2_d zae2
lab var zae2_o "Origin: ASAL / Non-ASAL"
lab var zae2_d "Destination: ASAL / Non-ASAL"
gen byte asal = (zae2_o == 1) if !missing(zae2_o)
lab var asal "ASAL county of origin"

gen byte mig_zone2 = 0 if mig == 0
replace  mig_zone2 = 1 if mig == 1 & zae2_o == zae2_d
replace  mig_zone2 = 2 if mig == 1 & zae2_o != zae2_d
lab def mig_zone2 0 "Non_Migrant" 1 "Migrant_within_ZAE2" 2 "Migrant_inter_ZAE2", replace
lab val mig_zone2 mig_zone2
lab var mig_zone2 "Migration status (ASAL / Non-ASAL)"

* Déplacements périurbains (robustesse) : Mombasa <-> Kwale/Kilifi/Lamu ; Nairobi <-> Kiambu/Kajiado/Machakos
capture drop periurb
gen byte periurb = (residence_prev == 1  & inlist(COUNTY, 2, 3, 5))      | ///
                   (COUNTY == 1          & inlist(residence_prev, 2, 3, 5)) | ///
                   (residence_prev == 47 & inlist(COUNTY, 22, 34, 16))   | ///
                   (COUNTY == 47         & inlist(residence_prev, 22, 34, 16))
lab var periurb "Peri-urban move (Mombasa/Nairobi metropolitan areas)"
*/

/*------------------------------------------------------------------------------
  A4. Zones : 4 ZAE + regroupement humide / non humide ; robustesses
------------------------------------------------------------------------------*/
capture drop zae_o metro_o periurb
gen byte zae_o = (zoneagroprev > 1) if !missing(zoneagroprev)
gen byte metro_o    = inlist(residence_prev, 1, 47)
gen byte periurb    = (residence_prev == 1  & inlist(COUNTY, 2, 3, 5))      | ///
                      (COUNTY == 1          & inlist(residence_prev, 2, 3, 5)) | ///
                      (residence_prev == 47 & inlist(COUNTY, 22, 34, 16))   | ///
                      (COUNTY == 47         & inlist(residence_prev, 22, 34, 16))
forvalues z = 1/4 {
    quietly count if tagc & zoneagroprev == `z'
    local nz`z' = r(N)
}
display "Comtés : humide `nz1' / semi-aride `nz2' / aride `nz3' / côtière `nz4'"
assert `nz1' == 24 & `nz2' == 11 & `nz3' == 8 & `nz4' == 4

/*------------------------------------------------------------------------------
  A5. Climat : anomalies 5, 10, 30 ans, centrées sur la moyenne des 47 comtés
  _z30_c, _z10_c, _z5_c : SD de 30 ans (principal)
      _z10o_c, _z5o_c      : SD propre à l'horizon (robustesse)
------------------------------------------------------------------------------*/
foreach v in precipjmoy nbjprecip tempmoy ndvi {
    foreach s in z30 z10 z5 z10o z5o {
        quietly summarize `v'_`s' if tagc
        capture drop `v'_`s'_c
        gen double `v'_`s'_c = `v'_`s' - r(mean)
    }
}

/*------------------------------------------------------------------------------
  A6. Diagnostic des valeurs manquantes par ZAE, puis
  Échantillon analytique commun (identique pour tous les horizons)
------------------------------------------------------------------------------*/
capture drop m_*
foreach v in education2 maritalstatus2 employment2 {
    gen byte m_`v' = missing(`v')
}
egen byte m_clim = rowmiss(*_z30_c *_z10_c *_z5_c *_z10o_c *_z5o_c)
replace m_clim = m_clim > 0
gen byte m_ctx = missing(z_pauvrete_alim_2015, z_prop_diplomes, z_prop_urbain, conflict_arm_z10)
tabstat m_education2 m_maritalstatus2 m_employment2 m_clim m_ctx, ///
        by(zoneagroprev) statistics(mean) format(%5.3f)

capture drop nmiss sample30 sample_mar
egen nmiss = rowmiss(mig_zone residence_prev sex agegrp3 education2 maritalstatus2 employment2 zoneagroprev ///
                     z_pauvrete_alim_2015 z_prop_diplomes z_prop_urbain conflict_arm_z10 ///
                     *_z30_c *_z10_c *_z5_c *_z10o_c *_z5o_c)
gen byte sample30   = (nmiss == 0)
gen byte sample_mar = sample30 & !missing(maritalstatus2)      // robustesse état matrimonial
tab zoneagroprev sample30, row 

count
local N0 = r(N)
count if sample30
display "N cible : " %12.0fc `N0' "   N analytique : " %12.0fc r(N)

capture drop tagc_s
egen byte tagc_s = tag(residence_prev) if sample30
count if tagc_s == 1
assert r(N) == 47
lab var tagc_s "One row per county, within the analytical sample"
*drop tagc_s

misstable summarize mig_zone sex agegrp3 education2 maritalstatus2 employment2 ///
                    z_pauvrete_alim_2015 z_prop_diplomes z_prop_urbain conflict_arm_z10 ///
                    precipjmoy_z5 precipjmoy_z10 precipjmoy_z30 zae_o

					
					
/*------------------------------------------------------------------------------
  A6. Libellés bilingues (label language) — l'anglais sert aux bases R
------------------------------------------------------------------------------*/
label language en, rename
lab def mz_en  0 "Non-migrants" 1 "Intra-AEZ migrants" 2 "Inter-AEZ migrants", replace
lab def sex_en 1 "Male" 2 "Female", replace
lab def age_en 1 "20–29" 2 "30–39" 3 "40–49" 4 "50–65", replace
lab def edu_en 1 "Primary or less" 2 "Secondary or higher", replace
lab def mar_en 1 "Single" 2 "Married" 3 "Separated/divorced/widowed", replace
lab def emp_en 1 "Inactive" 2 "Agricultural" 3 "Non-agricultural", replace
lab def zae_en 1 "Humid" 2 "Semi-Arid" 3 "Arid" 4 "Coastal", replace
lab def nh_en  0 "Humid" 1 "Semi-arid/arid/coastal", replace
lab val mig_zone mz_en
lab val sex sex_en
lab val agegrp3 age_en
lab val education2 edu_en
lab val maritalstatus2 mar_en
lab val employment2 emp_en
lab val zoneagroprev zae_en
lab val zae_o nh_en

lab var female             "Female (%)"
lab var agegrp3            "Age group (%)"
lab var education2         "Education (%)"
lab var maritalstatus2     "Marital status (%)"
lab var employment2        "Economic activity (%)"
lab var pauvrete_alim_2015 "Food poverty, origin county (%)"
lab var prop_diplomes      "Share of graduates, origin county (%)"
lab var prop_urbain        "Urban share, origin county (%)"
lab var conflict_arm_z10   "Armed conflict exposure (10-year anomaly)"
lab var precipjmoy_z30     "Rainfall intensity anomaly (30-year)"
lab var nbjprecip_z30      "Rainy days anomaly (30-year)"
lab var tempmoy_z30        "Temperature anomaly (30-year)"
lab var ndvi_z30           "NDVI anomaly (30-year)"
lab var zoneagroprev       "AEZ of origin"
lab var zae_o         "Agroecological context of origin"

label language fr, new copy
lab def mz_fr  0 "Non-migrants" 1 "Migrants intra-ZAE" 2 "Migrants inter-ZAE", replace
lab def sex_fr 1 "Homme" 2 "Femme", replace
lab def edu_fr 1 "Primaire ou moins" 2 "Secondaire ou plus", replace
lab def mar_fr 1 "Célibataire" 2 "Marié(e)" 3 "Séparé(e)/divorcé(e)/veuf(ve)", replace
lab def emp_fr 1 "Inactif" 2 "Agricole" 3 "Non agricole", replace
lab def zae_fr 1 "Humide" 2 "Semi-aride" 3 "Aride" 4 "Côtière", replace
lab def nh_fr  0 "Humide" 1 "Semi-aride/aride/côtière", replace
lab val mig_zone mz_fr
lab val sex sex_fr
lab val education2 edu_fr
lab val maritalstatus2 mar_fr
lab val employment2 emp_fr
lab val zoneagroprev zae_fr
lab val zae_o nh_fr
lab var female             "Sexe féminin (%)"
lab var agegrp3            "Groupe d'âge (%)"
lab var education2         "Niveau d'éducation (%)"
lab var maritalstatus2     "Situation matrimoniale (%)"
lab var employment2        "Activité économique (%)"
lab var pauvrete_alim_2015 "Pauvreté alimentaire du comté d'origine (%)"
lab var prop_diplomes      "Proportion diplômée du comté (%)"
lab var prop_urbain        "Proportion urbaine du comté (%)"
lab var conflict_arm_z10   "Exposition aux conflits armés (anomalie 10 ans)"
lab var precipjmoy_z30     "Anomalie d'intensité des pluies (30 ans)"
lab var nbjprecip_z30      "Anomalie du nombre de jours de pluie (30 ans)"
lab var tempmoy_z30        "Anomalie de température (30 ans)"
lab var ndvi_z30           "Anomalie de NDVI (30 ans)"
lab var zoneagroprev       "ZAE d'origine"
lab var zae_o         "Contexte agroécologique d'origine"
label language en
					
					
/*------------------------------------------------------------------------------
  A7. Sauvegardes : base Stata complète + bases pour R
------------------------------------------------------------------------------*/
compress
save "$ddata\2019_Baseindivanalyse_finale_kenya_modeles.dta", replace

* (a) Base individuelle pour R (variables du modèle uniquement)
preserve
    keep if sample30
    keep residence_prev COUNTY mig_zone periurb metro_o  ///
         sex agegrp3 education2 maritalstatus2 employment2 ///
         zoneagroprev zae_o ///
         z_pauvrete_alim_2015 z_prop_diplomes z_prop_urbain conflict_arm_z10 ///
         *_z5_c *_z10_c *_z30_c ///
		 *_z5o_c *_z10o_c 
    save "$ddata\Base_R_individus_art2.dta", replace
restore

* (b) Base agrégée en profils (beaucoup plus légère pour mblogit dans R : poids = n)
preserve
    keep if sample30
    keep residence_prev zoneagroprev zae_o periurb metro_o ///
		 z_pauvrete_alim_2015 z_prop_diplomes z_prop_urbain conflict_arm_z10 ///
          *_z5_c *_z10_c *_z30_c ///
		  *_z5o_c *_z10o_c
    duplicates drop residence_prev, force
	assert _N == 47
    tempfile comtes
    save `comtes'
restore

preserve
    keep if sample30
    gen byte un = 1
    collapse (sum) n = un, by(residence_prev mig_zone sex agegrp3 education2 ///
                             maritalstatus2 employment2 periurb)
    merge m:1 residence_prev using `comtes', assert(match) nogen
	quietly summarize n
    display "Profils : " _N "   Individus : " %12.0fc r(sum)
    save "$ddata\Base_R_profils_art2.dta", replace
restore

/*------------------------------------------------------------------------------
  A8. Robustesse « frontière agroécologique » : migrations vers Nairobi / Mombasa
      dest_metro : 0 = non-migrant ou migrant vers un autre comté
                   1 = migrant vers Nairobi (47) ; 2 = migrant vers Mombasa (1)
------------------------------------------------------------------------------*/
use "$ddata\2019_Baseindivanalyse_finale_kenya_modeles.dta", clear
label language en
keep if sample30

capture drop dest_metro
gen byte dest_metro = 0
replace  dest_metro = 1 if mig == 1 & COUNTY == 47
replace  dest_metro = 2 if mig == 1 & COUNTY == 1
lab def dest_metro 0 "Other destination / non-migrant" 1 "To Nairobi" 2 "To Mombasa", replace
lab val dest_metro dest_metro
lab var dest_metro "Destination métropolitaine (Nairobi / Mombasa)"

* Diagnostic : part des migrants retirés selon le type de migration et la ZAE d'origine
tab mig_zone dest_metro, row
tab zoneagroprev dest_metro if mig_zone == 1, row        // migrants intra-ZAE
tab zoneagroprev dest_metro if mig_zone == 2, row        // migrants inter-ZAE

* Effectifs des trois échantillons de sensibilité
count
display "Échantillon complet              : " %12.0fc r(N)
count if dest_metro != 1
display "Sans migrations vers Nairobi     : " %12.0fc r(N)
count if dest_metro != 2
display "Sans migrations vers Mombasa     : " %12.0fc r(N)
count if dest_metro == 0
display "Sans migrations vers les deux    : " %12.0fc r(N)

* Taux d'émigration par ZAE d'origine après exclusion (pour le texte)
gen byte e_intra = (mig_zone == 1)
gen byte e_inter = (mig_zone == 2)
foreach c in "dest_metro != 1" "dest_metro != 2" "dest_metro == 0" {
    display as result _n "--- `c' ---"
    tabstat e_intra e_inter if `c', by(zoneagroprev) statistics(mean) format(%6.4f)
}
drop e_intra e_inter

* ---- Variables de comté (identiques pour toutes les variantes : caractéristiques d'ORIGINE)
local cvars z_pauvrete_alim_2015 z_prop_diplomes z_prop_urbain conflict_arm_z10 zoneagroprev
foreach v in zae_o nonhumid_o metro_o {
    capture confirm variable `v'
    if !_rc local cvars `cvars' `v'
}
ds *_z30_c *_z10_c *_z5_c
local zv `r(varlist)'
capture ds *_z10o_c *_z5o_c
if !_rc local zv `zv' `r(varlist)'

preserve
    keep residence_prev `cvars' `zv'
    duplicates drop residence_prev, force
    assert _N == 47
    tempfile comtes
    save `comtes'
restore

* ---- Base profils principale, enrichie de dest_metro (remplace l'ancienne)
local byv residence_prev mig_zone sex agegrp3 education2 maritalstatus2 employment2 dest_metro
capture confirm variable periurb
if !_rc local byv `byv' periurb
gen byte un = 1
collapse (sum) n = un, by(`byv')
merge m:1 residence_prev using `comtes', assert(match) nogen
quietly summarize n
display "Profils : " _N "   Individus : " %12.0fc r(sum)
compress
save "$ddata\Base_R_profils2_art2.dta", replace

* ---- Bases de sensibilité séparées (vérifications Stata ; R utilise la base principale)
preserve
    drop if dest_metro == 1
    save "$ddata\Base_R_profils_art2_sansNairobi.dta", replace
restore
preserve
    drop if dest_metro == 2
    save "$ddata\Base_R_profils_art2_sansMombasa.dta", replace
restore
preserve
    keep if dest_metro == 0
    save "$ddata\Base_R_profils_art2_sansNairobiMombasa.dta", replace
restore


/*==============================================================================
  PARTIE B — RÉSULTATS DESCRIPTIFS
==============================================================================*/

/*------------------------------------------------------------------------------
  Tableau 1 — Caractéristiques selon le statut migratoire (FR / EN)
------------------------------------------------------------------------------*/
use "$ddata\2019_Baseindivanalyse_finale_kenya_modeles.dta", clear

local cvars pauvrete_alim_2015 prop_diplomes prop_urbain conflict_arm_z10 ///
			precipjmoy_z5 nbjprecip_z5 tempmoy_z5 ndvi_z5 ///
			precipjmoy_z10 nbjprecip_z10 tempmoy_z10 ndvi_z10 ///
            precipjmoy_z30 nbjprecip_z30 tempmoy_z30 ndvi_z30
foreach L in fr en {
    label language `L'
    if "`L'" == "fr" {
        local f1 "%5,1f"
        local f2 "%5,2f"
        local fn "%12.0f"
        local tit "Tableau 1 : Caractéristiques de la population étudiée selon le statut migratoire interne, Kenya, 2019"
        local nt1 "Note : pourcentages en colonne ; variables de comté : moyenne (écart-type). Différences entre statuts migratoires évaluées par le test du khi-deux de Pearson ; V de Cramér en note."
        local nt2 "Source : calculs de l'auteur, échantillon de 10 % du recensement du Kenya 2019 (KNBS), ACLED, CHIRPS, CHIRTS et GIMMS-3G+ V1.2."
    }
    else {
        local f1 "%5.1f"
        local f2 "%5.2f"
        local fn "%12.0fc"
        local tit "Table 1: Characteristics of the Study Population by Internal Migration Status, Kenya, 2019"
        local nt1 "Note: column percentages; county variables: mean (standard deviation). Differences across migration statuses assessed with Pearson's chi-squared test; Cramér's V in note."
        local nt2 "Source: author's calculations, 10% sample of the 2019 Kenya Population and Housing Census (KNBS), ACLED, CHIRPS, CHIRTS and GIMMS-3G+ V1.2."
    }
    dtable female i.agegrp3 ib1.education2 ib1.maritalstatus2 ib1.employment2 `cvars' if sample30, ///
        by(mig_zone) ///
        sample("Observations", statistics(frequency) place(items)) ///
        continuous(female, statistics(mean)) ///
        continuous(`cvars', statistics(mean sd)) ///
        factor(, statistics(fvpercent)) ///
        nformat(`fn' frequency) nformat(`f1' mean fvpercent sd) sformat("(%s)" sd) ///
        title("`tit'") note("`nt1'") note("`nt2'")
    collect style cell var[conflict_arm_z10 precipjmoy_z5 nbjprecip_z5 tempmoy_z5 ndvi_z5 ///
						   precipjmoy_z10 nbjprecip_z10 tempmoy_z10 ndvi_z10 ///
						   precipjmoy_z30 nbjprecip_z30 tempmoy_z30 ndvi_z30]#result[mean sd], ///
        nformat(`f2')
    collect export "$doutput\Table1_population_`L'.docx", replace
}
label language en

* Variables individuelles : V de Cramer
foreach v in sex agegrp3 education2 maritalstatus2 employment2 {
    quietly tab `v' mig_zone if sample30, chi2 V
    display "`v' : chi2 = " %12.1f r(chi2) "  p = " %6.4f r(p) "  V de Cramer = " %5.3f r(CramersV)
}




/*------------------------------------------------------------------------------
  Base comtés (47 obs.) : taux d'émigration de la population à risque (20–65 ans)
  -> R (Moran/LISA), Python (Figures 1 et 2), Tableau 2.  pct_* = tx_* du do-file 1
------------------------------------------------------------------------------*/
preserve
    gen byte e_tot   = (mig == 1)
    gen byte e_intra = (mig_zone == 1)
    gen byte e_inter = (mig_zone == 2)
    gen byte un = 1
    collapse (sum) n_pop = un (mean) pct_emig = e_tot pct_intra = e_intra pct_inter = e_inter ///
             (firstnm) zoneagroprev zae_o tx_emig tx_intra tx_inter                     ///
                       precipjmoy_z30 nbjprecip_z30 tempmoy_z30 ndvi_z30 conflict_arm_z10, ///
             by(residence_prev county_merge)
    foreach v in pct_emig pct_intra pct_inter {
        replace `v' = 100*`v'
    }
    gen byte nonhumid_o = zae_o                         // nom attendu par Python
    assert _N == 47
    isid residence_prev
	gen double d_emig  = pct_emig  - tx_emig			// contrôle : identique au do-file 1
    gen double d_intra = pct_intra - tx_intra
    gen double d_inter = pct_inter - tx_inter
    format d_* %12.2e
    list residence_prev county_merge n_pop pct_emig tx_emig d_emig d_intra d_inter ///
         if abs(d_emig) > 1e-6 | abs(d_intra) > 1e-6 | abs(d_inter) > 1e-6, clean noobs
    summarize d_emig d_intra d_inter
    assert abs(d_emig) < 1e-4 & abs(d_intra) < 1e-4 & abs(d_inter) < 1e-4   // < 0,0001 point de %
    drop d_*
    drop tx_emig tx_intra tx_inter
    sort residence_prev
    export delimited residence_prev county_merge zoneagroprev zae_o nonhumid_o n_pop pct_emig ///
           pct_intra pct_inter precipjmoy_z30 nbjprecip_z30 tempmoy_z30 ndvi_z30          ///
           conflict_arm_z10 using "$ddata\county_spatial_data.csv", nolabel replace
    save "$ddata\Base_comtes_emigration_art2.dta", replace

	
	
/*------------------------------------------------------------------------------
  Tableau 2 — Taux d'émigration par ZAE (moyenne non pondérée des 47 comtés)
------------------------------------------------------------------------------*/
    tempfile c47 z4 nh
    save `c47'
    collapse (count) comtes = residence_prev (mean) pct_emig pct_intra pct_inter, by(zoneagroprev)
    save `z4'
    use `c47' if zae_o == 1, clear
    collapse (count) comtes = residence_prev (mean) pct_emig pct_intra pct_inter
    gen zoneagroprev = 5
    save `nh'
    use `c47', clear
    collapse (count) comtes = residence_prev (mean) pct_emig pct_intra pct_inter
    gen zoneagroprev = 9
    append using `z4' `nh'
    sort zoneagroprev

    foreach L in fr en {
        capture drop groupe s_*
        gen str40 groupe = ""
        if "`L'" == "fr" {
            local g1 "Humide"
            local g2 "Semi-aride"
            local g3 "Aride"
            local g4 "Côtière"
            local g5 "  dont semi-aride, aride et côtière"
            local g9 "Ensemble"
            local h "Groupe d'origine|Comtés|Émigration totale (%)|Intra-ZAE (%)|Inter-ZAE (%)"
            local tit "Tableau 2 : Taux d'émigration intercomtés et caractéristiques agroécologiques des comtés d'origine"
            local nt "Note : moyennes non pondérées des taux des comtés (une observation par comté d'origine, 47 comtés). Taux : part des 20–65 ans résidant dans le comté en août 2018 qui résidaient dans un autre comté en août 2019. Source : calculs de l'auteur, recensement du Kenya 2019 (échantillon de 10 %)."
        }
        else {
            local g1 "Humid"
            local g2 "Semi-arid"
            local g3 "Arid"
            local g4 "Coastal"
            local g5 "  of which semi-arid, arid and coastal"
            local g9 "Total"
            local h "Origin group|Counties|Total emigration (%)|Intra-AEZ (%)|Inter-AEZ (%)"
            local tit "Table 2: Inter-County Emigration Rates and Agroecological Characteristics of Origin Counties"
            local nt "Note: unweighted means of county rates (one observation per origin county, 47 counties). Rate: share of people aged 20–65 living in the county in August 2018 who lived in another county in August 2019. Source: author's calculations, 2019 Kenya census (10% sample)."
        }
        foreach k in 1 2 3 4 5 9 {
            replace groupe = "`g`k''" if zoneagroprev == `k'
        }
        foreach v in emig intra inter {
            gen str8 s_`v' = string(pct_`v', "%5.1f")
            if "`L'" == "fr" replace s_`v' = subinstr(s_`v', ".", ",", .)
        }
        putdocx clear
        putdocx begin, font("Times New Roman", 10)
        putdocx paragraph
        putdocx text ("`tit'"), bold
        putdocx table t2 = data(groupe comtes s_emig s_intra s_inter), varnames ///
            border(all, nil) border(top) border(bottom) layout(autofitcontents)
        forvalues j = 1/5 {
            local hj : word `j' of `=subinstr("`h'", "|", `"" ""', .)'
        }
        tokenize "`h'", parse("|")
        putdocx table t2(1,1) = ("`1'"), bold
        putdocx table t2(1,2) = ("`3'"), bold halign(center)
        putdocx table t2(1,3) = ("`5'"), bold halign(center)
        putdocx table t2(1,4) = ("`7'"), bold halign(center)
        putdocx table t2(1,5) = ("`9'"), bold halign(center)
        putdocx table t2(1,.), border(bottom)
        putdocx table t2(.,2/5), halign(center)
        putdocx paragraph
        putdocx text ("`nt'"), font("Times New Roman", 8)
        putdocx save "$doutput\Table2_emigration_zones_`L'.docx", replace
    }
restore

/*------------------------------------------------------------------------------
  Annexes : contexte des comtés par ZAE (Kruskal-Wallis) et flux 4 × 4
------------------------------------------------------------------------------*/

/*------------------------------------------------------------------------------
  Tableau — Contexte et anomalies des 47 comtés selon la ZAE (4 zones)
  + test de Kruskal-Wallis (niveau comté)
------------------------------------------------------------------------------*/
preserve
    keep if tagc_s == 1
    dtable mig_zone `cvars', by(zoneagroprev) continuous(, statistics(mean sd)) ///
        nformat(%9.2f mean sd) sformat("(%s)" sd) ///
        export("$doutput\TableA_contexte_comtes_ZAE.docx", replace)
    foreach v of local cvars {
        quietly kwallis `v', by(zoneagroprev)
        display "`v' : KW chi2 = " %6.2f r(chi2_adj) "  p = " %6.4f chi2tail(r(df), r(chi2_adj))
    }
restore

* Variables de comté : eta (taille d'effet) et test avec erreurs-types regroupées par comté
* Corrélations de Spearman au niveau des comtés (47 observations)
use "$ddata\2019_Baseindivanalyse_finale_kenya_modeles.dta", clear
keep if sample30

gen byte e_intra = (mig_zone == 1)
gen byte e_inter = (mig_zone == 2)
collapse (mean) pct_intra = e_intra pct_inter = e_inter ///
         (firstnm) pauvrete_alim_2015 prop_diplomes prop_urbain conflict_arm_z10 ///
                   precipjmoy_z30 nbjprecip_z30 tempmoy_z30 ndvi_z30, by(residence_prev)
replace pct_intra = 100 * pct_intra
replace pct_inter = 100 * pct_inter
assert _N == 47

spearman pct_intra pct_inter pauvrete_alim_2015 prop_diplomes prop_urbain ///
         conflict_arm_z10 precipjmoy_z30 nbjprecip_z30 tempmoy_z30 ndvi_z30, ///
         stats(rho p) pw
		 
* Variables de comté : eta (taille d'effet) et test avec erreurs-types regroupées par comté
use "$ddata\2019_Baseindivanalyse_finale_kenya_modeles.dta", clear

foreach v in pauvrete_alim_2015 prop_diplomes prop_urbain conflict_arm_z10 ///
             precipjmoy_z30 nbjprecip_z30 tempmoy_z30 ndvi_z30 {
    quietly regress `v' i.mig_zone if sample30, vce(cluster residence_prev)
    local eta = sqrt(e(r2))                       // R² d'une régression sur une variable catégorielle = eta²
    quietly testparm i.mig_zone
    display "`v'" _col(25) "eta = " %5.3f `eta' "   p (SE regroupées par comté) = " %6.4f r(p)
}


/*------------------------------------------------------------------------------
  Figure — Flux migratoires entre zones (4 × 4, % selon la zone d'origine)
------------------------------------------------------------------------------*/
use "$ddata\2019_Baseindivanalyse_finale_kenya_modeles.dta", clear

preserve
    use "$ddata\2019_Fluxmigratoires_OD_Kenya.dta", clear
    collapse (sum) flux, by(zone_origin zone_destination)
    bysort zone_origin: egen tot = total(flux)
    gen pct_origin = 100*flux/tot
    heatplot pct_origin i.zone_origin i.zone_destination, values(format(%5.1f)) ///
        color(Blues) legend(off) xlabel(, valuelabel) ylabel(, valuelabel) ///
        xtitle("Destination AEZ") ytitle("Origin AEZ")
    graph export "$doutput\FigureA_flux_ZAE.png", width(2400) replace
restore


/*==============================================================================
  Figure A — Matrice des flux migratoires entre comtés, Kenya 2018-2019
  (à ajouter à la fin du do-file 4b ou dans un do-file séparé, après 0_master)
==============================================================================*/
capture which heatplot
if _rc ssc install heatplot
capture which colorpalette
if _rc ssc install palettes
capture findfile lcolrspace.mlib
if _rc ssc install colrspace
capture which labmask
if _rc ssc install labutil

* ---- 1. Matrice complète 47 × 47 (flux nuls inclus) --------------------------
use "$ddata\2019_Fluxmigratoires_OD_Kenya.dta", clear
collapse (sum) flux, by(county_origin county_destination)
fillin county_origin county_destination              // ajoute les paires sans migrant
replace flux = 0 if missing(flux)
drop _fillin
gen double ln_flux = ln(flux + 1)
replace ln_flux = . if county_origin == county_destination   // diagonale vide

* Noms des comtés (mêmes libellés pour l'origine et la destination)
lab def cty 1"Mombasa" 2"Kwale" 3"Kilifi" 4"Tana River" 5"Lamu" 6"Taita-Taveta" ///
    7"Garissa" 8"Wajir" 9"Mandera" 10"Marsabit" 11"Isiolo" 12"Meru" 13"Tharaka-Nithi" ///
    14"Embu" 15"Kitui" 16"Machakos" 17"Makueni" 18"Nyandarua" 19"Nyeri" 20"Kirinyaga" ///
    21"Murang'a" 22"Kiambu" 23"Turkana" 24"West Pokot" 25"Samburu" 26"Trans Nzoia" ///
    27"Uasin Gishu" 28"Elgeyo-Marakwet" 29"Nandi" 30"Baringo" 31"Laikipia" 32"Nakuru" ///
    33"Narok" 34"Kajiado" 35"Kericho" 36"Bomet" 37"Kakamega" 38"Vihiga" 39"Bungoma" ///
    40"Busia" 41"Siaya" 42"Kisumu" 43"Homa Bay" 44"Migori" 45"Kisii" 46"Nyamira" ///
    47"Nairobi", replace
lab val county_origin cty
lab val county_destination cty

* Zone agroécologique de chaque comté (Meru = semi-aride)
gen byte zae_o = 1 if inlist(county_origin,16,18,19,20,21,22,26,27,28,29,32,35,36,37,38,39,40,41,42,43,44,45,46,47)
replace  zae_o = 2 if inlist(county_origin,6,12,13,14,15,17,24,30,31,33,34)
replace  zae_o = 3 if inlist(county_origin,4,7,8,9,10,11,23,25)
replace  zae_o = 4 if inlist(county_origin,1,2,3,5)
gen byte zae_d = 1 if inlist(county_destination,16,18,19,20,21,22,26,27,28,29,32,35,36,37,38,39,40,41,42,43,44,45,46,47)
replace  zae_d = 2 if inlist(county_destination,6,12,13,14,15,17,24,30,31,33,34)
replace  zae_d = 3 if inlist(county_destination,4,7,8,9,10,11,23,25)
replace  zae_d = 4 if inlist(county_destination,1,2,3,5)
assert !missing(zae_o, zae_d)

* Rang des comtés triés par ZAE puis par code (humide 1-24, semi-aride 25-35, aride 36-43, côtière 44-47)
egen int rang_o = group(zae_o county_origin)
egen int rang_d = group(zae_d county_destination)
decode county_origin,      gen(nom_o)
decode county_destination, gen(nom_d)
labmask rang_o, values(nom_o)
labmask rang_d, values(nom_d)

summarize ln_flux, meanonly
local lnmax = ceil(r(max))

* ---- 2. Figures (FR / EN) -------------------------------------------------------
* Limites des 4 ZAE dans l'ordre des rangs : humide 1-24 | semi-aride 25-35 | aride 36-43 | côtière 44-47
local lignes ///
    (scatteri 24.5 0.5 24.5 47.5, recast(line) lcolor(black) lwidth(thin)) ///
    (scatteri 35.5 0.5 35.5 47.5, recast(line) lcolor(black) lwidth(thin)) ///
    (scatteri 43.5 0.5 43.5 47.5, recast(line) lcolor(black) lwidth(thin)) ///
    (scatteri 0.5 24.5 47.5 24.5, recast(line) lcolor(black) lwidth(thin)) ///
    (scatteri 0.5 35.5 47.5 35.5, recast(line) lcolor(black) lwidth(thin)) ///
    (scatteri 0.5 43.5 47.5 43.5, recast(line) lcolor(black) lwidth(thin))

foreach L in FR EN {
    if "`L'" == "FR" {
        local xt  "Comté de destination"
        local yt  "Comté d'origine"
        local lg  "ln(flux + 1)"
        local fmt "%5,3f"                 // virgule décimale
    }
    else {
        local xt  "County of destination"
        local yt  "County of origin"
        local lg  "ln(flow + 1)"
        local fmt "%5.3f"
    }

    heatplot ln_flux i.rang_o i.rang_d, ///
        color(Blues) levels(9) ///
        keylabels(, format(`fmt')) ///
        xlabel(, valuelabel angle(90) labsize(tiny) nogrid) ///
        ylabel(, valuelabel labsize(tiny) nogrid) yscale(reverse) ///
        xtitle("`xt'", size(small)) ytitle("`yt'", size(small)) ///
        legend(pos(3) cols(1) size(vsmall) symxsize(3) symysize(2.5) keygap(1) rowgap(0.3) ///
               region(lcolor(none)) subtitle("`lg'", size(small))) ///
        addplot(`lignes') ///
        graphregion(color(white) margin(small)) plotregion(margin(zero)) ///
        xsize(9) ysize(5.6)
    graph export "$doutput\FigureA_flux_OD_ZAE_`L'.png", width(3600) replace
    graph export "$doutput\FigureA_flux_OD_ZAE_`L'.pdf", replace
}
* ---- 3. Contrôle : part des flux restant dans la même ZAE -----------------------
gen byte meme_zae = (zae_o == zae_d) if county_origin != county_destination
tabstat flux if county_origin != county_destination, by(meme_zae) stat(sum)



log close