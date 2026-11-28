clear
set more off
capture log close

// Création du global pour le folder path du dossier de projet. 

	global dsource "C:\Users\pc\OneDrive - INRS\Doctorat INRS\Articles Thèse\Article2\"

// Création des globals folder paths pour les sous-dossiers

	global doutput "$dsource\output"
	global ddata "$dsource\data"
	global ddofiles "$dsource\dofiles"
	
	display "$dsource"
	display "$dsource\data"

	// Fusion des bases du climat (Précipitations et températures) et de l'environnement (NDVI)
	use "$ddata\Basechirps2_Kenya_1983_2019.dta", clear  //
	sort COUNTY year
	save, replace
	
	use "$ddata\Basendvi2_Kenya_1982-2019.dta", clear
	drop if annee==1982 // car dans la base chirps il n'y a pas de données pour l'année 1982
	rename annee year
	sort COUNTY year
	merge 1:1 COUNTY year using "$ddata\Basechirps2_Kenya_1983_2019.dta"
	tab _merge
	browse
	drop _merge
	lab var ndvi "NDVI moyen annuel - county"
	lab var ndvi_zone "NDVI moyen annuel - ZAE"
	lab var ndvi_mean "NDVI moyen annuel - national"
	lab var tempmoy "Température moyenne annuelle"
	lab var totprecip "Précipitations totales annuelles"
	lab var precipmoy "Précipitations moyennes annuelles par jour"
	lab var nbjprecip "Nombre annuel de jours de pluie"
	lab var precipjmoy "Précipitations moyennes annuelles par jour de pluie"
	
	save "$ddata\Base_clim_ndvi.dta", replace
	
	// Fusion des bases du clim-ndvi et ACLED
	use "$ddata\Baseacled_kenya2_052026.dta", clear
	sort COUNTY year
	save, replace
	
	use "$ddata\Base_clim_ndvi.dta", clear
	sort COUNTY year
	merge 1:1 COUNTY year using "$ddata\Baseacled_kenya2_052026.dta"
	tab _merge
	browse
	drop _merge
	
	
	save "$ddata\Base_clim_ndvi_conflits.dta", replace
	
	use "$ddata\Base_clim_ndvi_conflits.dta", clear
	save "$ddata\Base_clim_ndvi_conflits.csv", replace

	
// importation des données sur les variables économiques et financières agrégées
	import excel "$ddata\Kenya_Base_Pauvrete_et_Finance_County.xlsx", sheet("Sheet1") firstrow clear
	
	// Création de la variable COUNTY similaire à celle qui se trouve dans les autres bases avec lesquelles la fusion se fera
	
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
	
	lab def COUNTY 1"Mombasa" 2"Kwale" 3"Kilifi" 4"Tana River" 5"Lamu" 6"Taita-Taveta" ///
				   7"Garissa" 8"Wajir" 9"Mandera" 10"Marsabit" 11"Isiolo" 12"Meru" 	   ///
				   13"Tharaka-Nithi" 14"Embu" 15"Kitui" 16"Machakos" 17"Makueni"       ///
				  18"Nyandarua" 19"Nyeri" 20"Kirinyaga" 21"Murang'a" 22"Kiambu"    ///
				  23"Turkana" 24"West Pokot" 25"Samburu" 26"Trans Nzoia" 			   ///
				  27"Uasin Gishu"  28"Elgeyo-Marakwet" 29"Nandi" 30"Baringo" 		   ///
				  31"Laikipia" 32"Nakuru" 33"Narok" 34"Kajiado" 35"Kericho" 36"Bomet"  ///
				  37"Kakamega" 38"Vihiga" 39"Bungoma" 40"Busia" 41"Siaya" 42"Kisumu"   ///
				  43"Homabay" 44"Migori" 45"Kisii" 46"Nyamira" 47"Nairobi City"
	
	lab val COUNTY COUNTY
	lab var COUNTY "County"
	tab COUNTY
	
	sort COUNTY

	save "$ddata\2019_poverty_by_county_kenya.dta", replace // Base comportant pour chaque county les indicateurs de pauvreté (pauvreté Globale, Pauvreté extrême et pauvreté alimentaire), les recettes gouvernementales de 2014, 2015 et 2016 et la superficie et la densité de chaque county en 2019.
*/
	*use "$ddata\2019_poverty_by_county_kenya.dta", clear
	
	
	// Ajout des données sur les distances entre 
	

	// Ouvrir le dataset du recensement 
//	use "$ddata\2019TenPercent_Population and Household Modules_Kenya.dta", clear
	
// La suite consiste en 
	
	// Création de variables agrégées de niveau county

	// Recodage et Création des variables individuelles


	
// FIN
	

	
	
