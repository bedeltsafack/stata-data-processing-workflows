/*===========================================================================
  3_fusion_finale_art2.do
  Fusion : base individuelle (1) + anomalies climat/conflit (2) (uniquement cohorte 2017) + PIB
  + variables quasi-constantes de comté (superficie, densité, pauvreté...)
  Production de la base d'analyse finale et de la base carte.
  
  CORRECTION ARTICLE 2 (version corrigée) :
  - La base d'anomalies utilisée est désormais Base_anomalies_2017_kenya.dta
    (cohorte migratoire unique, exposition 2017 ; cf. 2b_clim_env_conflits_
    art2_corrige.do), avec des noms de variables génériques (precipjmoy_z30,
    etc., sans suffixe d'année de cohorte). La logique de fusion (merge m:1
    county_merge, sans clé d'année/cohorte) était déjà correcte dans la
    version précédente et reste inchangée.
  - residence_prev provient désormais de la base individuelle corrigée
    (construite sur P20 et non plus P20c) ; aucun changement de code n'est
    nécessaire ici, la correction se propage automatiquement.
===========================================================================*/

clear all
set more off
capture log close
log using "3_fusion_finale_art2.log", replace text

/*---------------------------------------------------------------------------
  Étape 1 — Base individuelle : annee_ref + passage au nom de comté ACLED
---------------------------------------------------------------------------*/
use "$ddata\2019_Baseindivanalyse_kenya.dta", clear


* Correspondance résidence_prev (nom recensement) -> nom ACLED
* Seules 3 orthographes divergent entre les deux sources (vérifié) :
* Homabay/Homa Bay, Taita-Taveta/Taita Taveta, Nairobi City/Nairobi
decode residence_prev, gen(county_name_census)
gen county_merge = county_name_census
replace county_merge = "Homa Bay"     if county_name_census == "Homabay"
replace county_merge = "Taita Taveta" if county_name_census == "Taita-Taveta"
replace county_merge = "Nairobi"      if county_name_census == "Nairobi City"
drop county_name_census


** vérification avant fusion
assert !missing(county_merge)
tab county_merge

/*---------------------------------------------------------------------------
  Étape 2 — Fusion climat/NDVI/conflit (variable selon annee_ref)
---------------------------------------------------------------------------*/
merge m:1 county_merge using "$ddata\Base_anomalies_2017_kenya.dta" // à supprimer

*merge m:1 county_merge annee_ref using "$ddata\Base_anomalies_par_cohorte.dta"
tab _merge
* Attendu : _merge==2 = 0 (aucune ligne d'anomalie orpheline) ;
* _merge==1 = individus dont county_merge/annee_ref n'a pas trouvé de correspondance
* (à investiguer si nombre anormalement élevé)
drop if _merge==2
drop _merge

/*
*** Vérifications
use "$ddata\Base_anomalies_par_cohorte.dta", clear

tabstat precipjmoy_z30 nbjprecip_z30 tempmoy_z30 ndvi_z30, ///
    by(annee_ref) ///
    statistics(n mean sd min p25 p50 p75 max)
*/
/*	
preserve
collapse ///
    (mean) precipjmoy_z30 nbjprecip_z30 tempmoy_z30 ndvi_z30, ///
    by(annee_ref)

list, clean

restore
*/


	
/*---------------------------------------------------------------------------
  Étape 3 — PIB (format large -> long, puis fusion sur annee_ref)
---------------------------------------------------------------------------*/
preserve
    use "$ddata\2019_poverty_by_county_kenya.dta", clear
    * (si déjà en .dta après import, adapter la ligne ci-dessus)
	/*
    gen COUNTY=1 if County=="Mombasa"
    replace COUNTY=2 if County=="Kwale"
    replace COUNTY=3 if County=="Kilifi"
    replace COUNTY=4 if County=="Tana River"
    replace COUNTY=5 if County=="Lamu"
    replace COUNTY=6 if County=="Taita-Taveta"
    replace COUNTY=7 if County=="Garissa"
    replace COUNTY=8 if County=="Wajir"
    replace COUNTY=9 if County=="Mandera"
    replace COUNTY=10 if County=="Marsabit"
    replace COUNTY=11 if County=="Isiolo"
    replace COUNTY=12 if County=="Meru"
    replace COUNTY=13 if County=="Tharaka-Nithi"
    replace COUNTY=14 if County=="Embu"
    replace COUNTY=15 if County=="Kitui"
    replace COUNTY=16 if County=="Machakos"
    replace COUNTY=17 if County=="Makueni"
    replace COUNTY=18 if County=="Nyandarua"
    replace COUNTY=19 if County=="Nyeri"
    replace COUNTY=20 if County=="Kirinyaga"
    replace COUNTY=21 if County=="Murang'a"
    replace COUNTY=22 if County=="Kiambu"
    replace COUNTY=23 if County=="Turkana"
    replace COUNTY=24 if County=="West Pokot"
    replace COUNTY=25 if County=="Samburu"
    replace COUNTY=26 if County=="Trans-Nzoia"
    replace COUNTY=27 if County=="Uasin Gishu"
    replace COUNTY=28 if County=="Elgeyo-Marakwet"
    replace COUNTY=29 if County=="Nandi"
    replace COUNTY=30 if County=="Baringo"
    replace COUNTY=31 if County=="Laikipia"
    replace COUNTY=32 if County=="Nakuru"
    replace COUNTY=33 if County=="Narok"
    replace COUNTY=34 if County=="Kajiado"
    replace COUNTY=35 if County=="Kericho"
    replace COUNTY=36 if County=="Bomet"
    replace COUNTY=37 if County=="Kakamega"
    replace COUNTY=38 if County=="Vihiga"
    replace COUNTY=39 if County=="Bungoma"
    replace COUNTY=40 if County=="Busia"
    replace COUNTY=41 if County=="Siaya"
    replace COUNTY=42 if County=="Kisumu"
    replace COUNTY=43 if County=="Homa Bay"
    replace COUNTY=44 if County=="Migori"
    replace COUNTY=45 if County=="Kisii"
    replace COUNTY=46 if County=="Nyamira"
    replace COUNTY=47 if County=="Nairobi"
	
	*/
    rename COUNTY residence_prev
	
	lab def residence_prev 1"Mombasa" 2"Kwale" 3"Kilifi" 4"Tana River" 5"Lamu" 6"Taita-Taveta" ///
						   7"Garissa" 8"Wajir" 9"Mandera" 10"Marsabit" 11"Isiolo" 12"Meru" 	   ///
						   13"Tharaka-Nithi" 14"Embu" 15"Kitui" 16"Machakos" 17"Makueni"       ///
						   18"Nyandarua" 19"Nyeri" 20"Kirinyaga" 21"Murang'a" 22"Kiambu"    ///
						   23"Turkana" 24"West Pokot" 25"Samburu" 26"Trans-Nzoia" 			   ///
						   27"Uasin Gishu" 28"Elgeyo-Marakwet" 29"Nandi" 30"Baringo" 		   ///
						   31"Laikipia" 32"Nakuru" 33"Narok" 34"Kajiado" 35"Kericho" 36"Bomet"  ///
						   37"Kakamega" 38"Vihiga" 39"Bungoma" 40"Busia" 41"Siaya" 42"Kisumu"   ///
						   43"Homa Bay" 44"Migori" 45"Kisii" 46"Nyamira" 47"Nairobi"
	
	lab val residence_prev residence_prev

    * Reshape large -> long sur les seules colonnes PIB_YYYY
    keep residence_prev PIB_2013 PIB_2014 PIB_2015 PIB_2016 PIB_2017 PIB_2018 PIB_2019			

	/*
	reshape long PIB_, i(residence_prev) j(annee_ref)
    rename PIB_ PIB
    lab var PIB "PIB du comté (annee_ref)"
    tempfile pib_long
    save `pib_long', replace
	*/
	tempfile pib
	save `pib', replace
restore

*merge m:1 residence_prev annee_ref using `pib_long', keep(1 3) nogen
merge m:1 residence_prev using `pib', keep(1 3) nogen

/*---------------------------------------------------------------------------
  Étape 4 — Variables quasi-constantes du comté (superficie, densité, pauvreté,
  recettes fiscales, centres hospitaliers) : une seule fusion, sans annee_ref
---------------------------------------------------------------------------*/
preserve
    use "$ddata\2019_poverty_by_county_kenya.dta", clear

    rename COUNTY residence_prev
	
	lab def residence_prev 1"Mombasa" 2"Kwale" 3"Kilifi" 4"Tana River" 5"Lamu" 6"Taita-Taveta" ///
						   7"Garissa" 8"Wajir" 9"Mandera" 10"Marsabit" 11"Isiolo" 12"Meru" 	   ///
						   13"Tharaka-Nithi" 14"Embu" 15"Kitui" 16"Machakos" 17"Makueni"       ///
						   18"Nyandarua" 19"Nyeri" 20"Kirinyaga" 21"Murang'a" 22"Kiambu"    ///
						   23"Turkana" 24"West Pokot" 25"Samburu" 26"Trans-Nzoia" 			   ///
						   27"Uasin Gishu" 28"Elgeyo-Marakwet" 29"Nandi" 30"Baringo" 		   ///
						   31"Laikipia" 32"Nakuru" 33"Narok" 34"Kajiado" 35"Kericho" 36"Bomet"  ///
						   37"Kakamega" 38"Vihiga" 39"Bungoma" 40"Busia" 41"Siaya" 42"Kisumu"   ///
						   43"Homa Bay" 44"Migori" 45"Kisii" 46"Nyamira" 47"Nairobi"
	
	lab val residence_prev residence_prev
	lab var residence_prev "County of previous residence"
	
	tempfile 2019_poverty_by_county_kenya2
	save `2019_poverty_by_county_kenya2', replace
	summarize Superficie, d
	
restore	

merge m:1 residence_prev using `2019_poverty_by_county_kenya2', ///
      keep(1 3) nogen keepusing(Superficie Densité ///
	  Pauvrete_alimentaire_2015 Pauvrete_globale_2015 Pauvrete_extreme_2015 ///
      Recette_2014 Recette_2015 Recette_2016 Hôpital_2015)
* (adapter les noms de variables exacts à ceux de votre fichier)

/*---------------------------------------------------------------------------
  Étape 4b — Vulnérabilité agroécologique (niveau comté)
  Médianes calculées sur les 47 comtés, PAS sur les individus
  (sinon les comtés peuplés pèseraient davantage dans la médiane)
  Seuils ethniques : groupes représentant >= 10 % ou >= 20 % de la population
---------------------------------------------------------------------------*/
preserve

    keep residence_prev n_eth5 n_eth10 n_eth20 frac_eth
    duplicates drop residence_prev, force
    assert _N == 47
    tempfile eth
    save `eth', replace

    use "$ddata\Base_terres_HYDE_2017_art2.dta", clear
    rename COUNTY residence_prev
    keep residence_prev superficie_km2 cultures_km2 paturage_km2 part_cultures part_paturage
    merge 1:1 residence_prev using `eth', assert(match) nogen

    * Médianes des 47 comtés
    quietly summarize part_cultures, detail
    scalar med_cult = r(p50)
    quietly summarize part_paturage, detail
    scalar med_past = r(p50)
    display "Médiane part cultures  : " med_cult
    display "Médiane part pâturages : " med_past

    * Conditions foncières
    gen byte cult_haut = part_cultures > med_cult
    gen byte past_haut = part_paturage > med_past

    * Conditions ethniques
    gen byte diversite2  = n_eth10 >= 2      // >= 2 groupes de 10 %+
    gen byte diversite3  = n_eth10 >= 3      // >= 3 groupes de 10 %+
    gen byte diversite22 = n_eth20 >= 2      // >= 2 groupes de 20 %+
    gen byte diversite33 = n_eth20 >= 3      // >= 3 groupes de 20 %+

    * Indicateurs — seuil 10 %
    gen byte vuln_et    =  cult_haut & past_haut  & diversite2
    gen byte vuln_ou    = (cult_haut | past_haut) & diversite2
    gen byte vuln_et3   =  cult_haut & past_haut  & diversite3
    gen byte vuln_ou3   = (cult_haut | past_haut) & diversite3

    * Indicateurs — seuil 20 %
    gen byte vuln_et20  =  cult_haut & past_haut  & diversite22
    gen byte vuln_ou20  = (cult_haut | past_haut) & diversite22
    gen byte vuln_et20_3 =  cult_haut & past_haut  & diversite33
    gen byte vuln_ou20_3 = (cult_haut | past_haut) & diversite33

    * Libellés
    lab var part_cultures "Part du territoire en terres cultivées, 2017 (HYDE 3.5)"
    lab var part_paturage "Part du territoire en pâturages et parcours, 2017 (HYDE 3.5)"
    lab var cult_haut   "Terres cultivées > médiane"
    lab var past_haut   "Pâturages > médiane"
    lab var diversite2  "Au moins 2 groupes ethniques >= 10 %"
    lab var diversite3  "Au moins 3 groupes ethniques >= 10 %"
    lab var diversite22 "Au moins 2 groupes ethniques >= 20 %"
    lab var diversite33 "Au moins 3 groupes ethniques >= 20 %"
    lab var vuln_et     "Vuln. agroécologique : cultures ET pâturages > médiane, >= 2 ethnies (10 %)"
    lab var vuln_ou     "Vuln. agroécologique : cultures OU pâturages > médiane, >= 2 ethnies (10 %)"
    lab var vuln_et3    "Vuln. agroécologique (ET), >= 3 ethnies (10 %)"
    lab var vuln_ou3    "Vuln. agroécologique (OU), >= 3 ethnies (10 %)"
    lab var vuln_et20   "Vuln. agroécologique (ET), >= 2 ethnies (20 %)"
    lab var vuln_ou20   "Vuln. agroécologique (OU), >= 2 ethnies (20 %)"
    lab var vuln_et20_3 "Vuln. agroécologique (ET), >= 3 ethnies (20 %)"
    lab var vuln_ou20_3 "Vuln. agroécologique (OU), >= 3 ethnies (20 %)"

    * Combien de comtés à 1 ?
    tab1 cult_haut past_haut diversite2 diversite3 diversite22 diversite33
    tab1 vuln_et vuln_ou vuln_et3 vuln_ou3 vuln_et20 vuln_ou20 vuln_et20_3 vuln_ou20_3

    * Le OU apporte-t-il quelque chose au-delà de la diversité ethnique ?
    tab vuln_ou   diversite2
    tab vuln_ou20 diversite22

    list residence_prev part_cultures part_paturage n_eth10 n_eth20 ///
         vuln_et vuln_ou vuln_et20 vuln_ou20 ///
         if vuln_et | vuln_ou | vuln_et20 | vuln_ou20, clean noobs

    keep residence_prev part_cultures part_paturage cult_haut past_haut ///
         diversite2 diversite3 diversite22 diversite33 ///
         vuln_et vuln_ou vuln_et3 vuln_ou3 ///
         vuln_et20 vuln_ou20 vuln_et20_3 vuln_ou20_3
    tempfile vuln
    save `vuln', replace

restore

merge m:1 residence_prev using `vuln', assert(match) nogen

save "$ddata\2019_Baseindivanalyse_finale_kenya.dta", replace

/*---------------------------------------------------------------------------
  Étape 5 — Base carte : zone + solde net + anomalies 2019 (climat z30, conflit z10)
---------------------------------------------------------------------------*/
use "$ddata\2019_Baseindivanalyse_finale_kenya.dta", clear

collapse (firstnm) zoneagroprev pop_risque n_emig n_intra n_inter ///
                   tx_emig tx_intra tx_inter part_inter part_intra ///
                   pop_risque_est n_emig_est n_intra_est n_inter_est ///
                   solde_net total_immig total_mig Superficie Densité ///
                   n_eth10 n_eth20 frac_eth ///
                   vuln_et vuln_ou vuln_et20 vuln_ou20, by(residence_prev county_merge)

gen byte zae_o = (zoneagroprev > 1)
lab def zae_o 0 "Humid" 1 "Semi-arid/arid/coastal", replace
lab val zae_o zae_o
				   
merge 1:1 county_merge using "$ddata\Base_anomalies_carte_2019.dta", nogen

*lab def zoneagroprev 1"Humid" 2"Semi-Arid" 3"Arid" 4"Coastal"
		lab val zoneagroprev zoneagroprev
		lab var zoneagroprev "Type of agro-ecological zone in county of previous residence"
		tab zoneagroprev

assert _N == 47
tabstat tx_emig tx_intra tx_inter, by(zoneagroprev) statistics(mean min max) format(%5.2f)
		
save "$ddata\2019_Basecarte_kenya.dta", replace
export delimited using "$ddata\2019_Basecarte_kenya.csv", nolabel replace


log close





