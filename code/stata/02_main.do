**==============================================================================
** 02_main.do
** Cleaning BIHS modules, building the household panel and estimating the models
**==============================================================================


**-------------------- Pupils in each household in 2018 --------------------

use a01 mid_b2 b2_05 b2_07 b2_10 b2_12a b2_12b using "$school_r3", clear

** dropping duplicate members
duplicates report a01 mid_b2
duplicates drop a01 mid_b2, force

** looking at school type and class codes before using them
tab b2_05, missing
tab b2_10, missing

** keeping regular classes only, special codes are below class I, religious or not admitted
gen byte class_2018 = b2_10 if inrange(b2_10, 1, 17)
label variable class_2018 "Class attended in 2018"

** flagging the type of school each child attends
gen byte enrolled_2017   = b2_07 == 1
gen byte govt_school     = b2_05 == 1
gen byte nongovt_school  = inlist(b2_05, 2, 3, 4, 5, 6, 7, 8, 10, 11, 12)
gen byte govt_primary    = inrange(class_2018, 1, 5)  & enrolled_2017 & govt_school
gen byte nongovt_primary = inrange(class_2018, 1, 5)  & enrolled_2017 & nongovt_school
gen byte govt_secondary  = inrange(class_2018, 6, 10) & enrolled_2017 & govt_school
gen byte stipend_child   = inlist(5, b2_12a, b2_12b)

** saving the pupil-level file for the stipend coverage table and figure
preserve
keep if enrolled_2017 & inrange(class_2018, 1, 12)
gen byte school_level = .
replace school_level = 1 if inrange(class_2018, 1, 5)   & govt_school
replace school_level = 2 if inrange(class_2018, 1, 5)   & nongovt_school
replace school_level = 3 if inrange(class_2018, 6, 10)  & govt_school
replace school_level = 4 if inrange(class_2018, 6, 10)  & nongovt_school
replace school_level = 5 if inrange(class_2018, 11, 12) & (govt_school | nongovt_school)
label define school_level 1 "Govt primary" 2 "Non-govt primary" 3 "Govt secondary" ///
    4 "Non-govt secondary" 5 "Higher secondary"
label values school_level school_level
keep a01 mid_b2 class_2018 govt_school nongovt_school school_level stipend_child
save "$data/pupils_child_2018.dta", replace
restore

** collapsing to one row per household
collapse (max) has_govt_primary    = govt_primary    ///
               has_nongovt_primary = nongovt_primary ///
               has_govt_secondary  = govt_secondary  ///
               has_stipend         = stipend_child   ///
         (sum) n_govt_primary      = govt_primary    ///
               n_stipend           = stipend_child, by(a01)

save "$data/pupils_2018.dta", replace


**-------------------- Household controls --------------------

** counting current members aged 5-12 in 2018
use a01 mid b1_02 mem_stat using "$roster_r3", clear
keep if inlist(mem_stat, 0, 1, 2, 3, 4, 5, 66) | missing(mem_stat)
gen byte child_5_12 = inrange(b1_02, 5, 12)
collapse (max) has_child_5_12 = child_5_12, by(a01)
save "$data/children_2018.dta", replace

** flagging households with an international migrant by 2018
use a01 v1_11 using "$migrant_r3", clear
gen byte intl_migrant = v1_11 > 0 & !missing(v1_11)
collapse (max) has_migrant = intl_migrant, by(a01)
save "$data/migrants_2018.dta", replace

** adding owned land in 2015 in decimals from the plot roster
use a01 plotid g02 g06 using "$land_r2", clear
duplicates report a01 plotid
tabstat g02, statistics(n mean p50 p99 max)
gen land_owned = g02 if inlist(g06, 1, 2, 6, 7, 8, 10, 12)
collapse (sum) land_owned_2015 = land_owned, by(a01)
label variable land_owned_2015 "Owned land 2015, decimals"
save "$data/land_2015.dta", replace


**-------------------- Mobile banking panel 2015 and 2018 --------------------

use a01 q_13 q_20 q_20d_1 q_20d_2 q_20d_3 using "$q_r2", clear
gen round = 2
append using "$q_r3", keep(a01 q_13 q_20 q_20d_1 q_20d_2 q_20d_3)
replace round = 3 if missing(round)

** keeping original households only, split households have decimal ids
keep if a01 == floor(a01)
duplicates report a01 round

** setting phone counts above 10 to 10
tabstat q_20, by(round) statistics(n mean p50 p99 max)
gen n_phones = min(q_20, 10) if !missing(q_20)
label variable n_phones "Working mobile phones"

** building mobile banking outcomes from the three provider slots
gen byte any_mfs   = 0
gen byte bkash     = 0
gen byte other_mfs = 0
forvalues k = 1/3 {
    replace any_mfs   = 1 if inrange(q_20d_`k', 1, 5)
    replace bkash     = 1 if q_20d_`k' == 1
    replace other_mfs = 1 if q_20d_`k' == 5
}
gen byte any_phone   = n_phones > 0 if !missing(n_phones)
gen byte electricity = q_13 == 1    if inlist(q_13, 1, 2)

label variable any_mfs     "Any mobile banking"
label variable bkash       "Uses bKash"
label variable other_mfs   "Uses other provider incl. SureCash"
label variable any_phone   "Owns a mobile phone"
label variable electricity "Electricity connection"

drop q_13 q_20 q_20d_*
save "$data/mfs_panel.dta", replace


**-------------------- Women's phone use, remittances and savings --------------------

foreach r in 2 3 {
    ** adding women's own phone and its use for financial transactions
    use a01 we7b_11 we7b_13_1 we7b_13_2 we7b_13_3 using "${women_r`r'}", clear
    gen byte woman_owns_phone = we7b_11 == 1 if !missing(we7b_11)
    gen byte woman_phone_fin  = inlist(2, we7b_13_1, we7b_13_2, we7b_13_3)
    collapse (max) woman_owns_phone woman_phone_fin, by(a01)
    gen round = `r'
    save "$data/women_phone_r`r'.dta", replace

    ** adding remittances received and the channel used
    use a01 v2_01 v2_06 v2_07 using "${remit_r`r'}", clear
    gen byte any_remit    = v2_01 == 1
    gen byte remit_mobile = v2_01 == 1 & v2_07 == 10
    gen remit_amount      = v2_06 if v2_01 == 1
    collapse (max) any_remit remit_mobile (sum) remit_amount, by(a01)
    gen round = `r'
    save "$data/remit_r`r'.dta", replace

    ** adding savings held by any member
    use a01 e06 using "${saving_r`r'}", clear
    collapse (sum) savings = e06, by(a01)
    gen byte any_savings = savings > 0
    gen round = `r'
    save "$data/savings_r`r'.dta", replace
}

** stacking the two rounds of each outcome into one file
foreach f in women_phone remit savings {
    use "$data/`f'_r2.dta", clear
    append using "$data/`f'_r3.dta"
    keep if a01 == floor(a01)
    save "$data/`f'.dta", replace
}


**-------------------- Analysis panel --------------------

use "$data/mfs_panel.dta", clear

** adding the 2015 village and division, and the sample type from round 1
merge m:1 a01 using "$a_r2", keepusing(Village div_name District_Name) keep(match) nogenerate
merge m:1 a01 using "$a_r1", keepusing(hh_type) keep(match) nogenerate

** cleaning string geography with extra spaces, mixed case and numbers stored as text
foreach v in div_name District_Name {
    replace `v' = proper(strtrim(itrim(`v')))
}
destring Village, gen(village_id) force
egen div_id = group(div_name)

** keeping the nationally representative sample, round 1 type 2
keep if hh_type == 2

** adding pupils and controls, zero when the household is not in the module
foreach f in pupils_2018 children_2018 migrants_2018 land_2015 {
    merge m:1 a01 using "$data/`f'.dta", keep(master match) nogenerate
}
foreach v in has_govt_primary has_nongovt_primary has_govt_secondary ///
             has_stipend n_govt_primary n_stipend has_child_5_12 has_migrant land_owned_2015 {
    replace `v' = 0 if missing(`v')
}

** adding women's phone use, remittances and savings by round
foreach f in women_phone remit savings {
    merge 1:1 a01 round using "$data/`f'.dta", keep(master match) nogenerate
}
foreach v in any_remit remit_mobile remit_amount savings any_savings {
    replace `v' = 0 if missing(`v')
}

** capping very large remittance and savings amounts at the 99th percentile
foreach v in remit_amount savings {
    summarize `v' if `v' > 0, detail
    replace `v' = r(p99) if `v' > r(p99) & !missing(`v')
}
gen log_remit   = ln(1 + remit_amount)
gen log_savings = ln(1 + savings)
label variable woman_owns_phone "Woman owns a phone"
label variable woman_phone_fin  "Woman uses phone for money"
label variable any_remit        "Any remittance"
label variable remit_mobile     "Remittance by mobile"
label variable remit_amount     "Remittances, Tk"
label variable any_savings      "Any savings"
label variable savings          "Savings, Tk"

** keeping households seen in both rounds
bysort a01: gen n_rounds = _N
keep if n_rounds == 2
drop n_rounds

** reporting missing values in the analysis variables
misstable summarize any_mfs bkash other_mfs any_phone electricity ///
    woman_phone_fin any_remit savings

** building the treatment interactions with the post period
gen byte post = round == 3
foreach g in govt_primary nongovt_primary govt_secondary stipend child_5_12 migrant {
    gen byte post_`g' = post * has_`g'
}
label variable post_govt_primary    "Govt primary pupil X 2018"
label variable post_nongovt_primary "Non-govt primary pupil X 2018"
label variable post_govt_secondary  "Govt secondary pupil X 2018"
label variable post_stipend         "Stipend receiver X 2018"
label variable post_child_5_12      "Child aged 5-12 X 2018"
label variable post_migrant         "International migrant X 2018"
label variable has_govt_primary     "Govt primary pupil"

** building the dose, baseline wealth trends and household groups
gen byte post_dose  = post * min(n_govt_primary, 3)
gen byte post_nstip = post * min(n_stipend, 3)
forvalues d = 1/3 {
    gen byte post_n`d' = post * (min(n_govt_primary, 3) == `d')
}
bysort a01 (round): gen byte elec_2015 = electricity[1]
gen post_elec_2015 = post * elec_2015
gen post_log_land  = post * ln(1 + land_owned_2015)
bysort a01: egen phone_both = min(any_phone)
gen byte landless = land_owned_2015 < 50
label variable post_dose  "No. of govt primary pupils X 2018"
label variable post_nstip "No. of stipend receivers X 2018"
label variable post_n1   "1 pupil"
label variable post_n2   "2 pupils"
label variable post_n3   "3+ pupils"

** grouping households for the descriptive figures
gen byte pupil_group = 3
replace pupil_group = 2 if has_nongovt_primary == 1 & has_govt_primary == 0
replace pupil_group = 1 if has_govt_primary == 1
label define pupil_group 1 "Govt primary pupil" 2 "Non-govt primary only" 3 "No primary pupil"
label values pupil_group pupil_group

compress
save "$data/stipend_panel.dta", replace


**-------------------- Main estimates --------------------

** setting the fixed effects, controls and pupil groups for every specification
local did_fe   absorb(a01 village_id#round) vce(cluster village_id)
local controls post_child_5_12 post_migrant
local groups   post_govt_primary post_nongovt_primary post_govt_secondary

** Table 2 and Figure 2. main difference-in-differences
eststo m1: reghdfe any_mfs   post_govt_primary `controls', `did_fe'
eststo m2: reghdfe any_mfs   `groups' `controls', `did_fe'
eststo m3: reghdfe bkash     `groups' `controls', `did_fe'
eststo m4: reghdfe other_mfs `groups' `controls', `did_fe'

** Table 3. robustness of the main effect
eststo r1: reghdfe any_mfs post_dose post_nongovt_primary post_govt_secondary `controls', `did_fe'
eststo r2: reghdfe any_mfs post_stipend `controls', `did_fe'
eststo r3: reghdfe any_mfs post_govt_primary `controls' if has_govt_primary | has_nongovt_primary, `did_fe'
eststo r4: reghdfe any_mfs `groups' `controls' if phone_both == 1, `did_fe'
eststo r5: reghdfe any_mfs `groups' `controls' post_elec_2015 post_log_land, `did_fe'

** Table 4. women's phone use, remittances and savings
local i = 0
foreach y in woman_owns_phone woman_phone_fin any_remit remit_mobile log_remit any_savings {
    local ++i
    eststo x`i': reghdfe `y' `groups' `controls', `did_fe'
}

** Table A8. phones and electricity as outcomes, electricity as a placebo
eststo ph1: reghdfe any_phone   `groups' `controls', `did_fe'
eststo ph2: reghdfe n_phones    `groups' `controls', `did_fe'
eststo ph3: reghdfe electricity `groups' `controls', `did_fe'

** Table 5. dose response by number of government primary pupils and stipend receivers
eststo dose: reghdfe any_mfs post_n1 post_n2 post_n3 post_nongovt_primary post_govt_secondary ///
    `controls', `did_fe'
eststo dose_int: reghdfe any_mfs post_dose `controls' if has_govt_primary == 1, `did_fe'
eststo nstip: reghdfe any_mfs post_nstip post_nongovt_primary post_govt_secondary `controls', `did_fe'

** adding the 2015 outcome mean to each model and saving it
foreach m in m1 m2 m3 m4 r1 r2 r3 r4 r5 x1 x2 x3 x4 x5 x6 ph1 ph2 ph3 dose dose_int nstip {
    estimates restore `m'
    summarize `e(depvar)' if e(sample) & round == 2, meanonly
    estadd scalar base_mean = r(mean)
    estimates save "$data/est_`m'", replace
}


**-------------------- Appendix estimates --------------------

** Table A2. heterogeneity by land and electricity
gen byte post_gp_landless = post_govt_primary * landless
gen byte post_landless    = post * landless
gen byte post_gp_elec     = post_govt_primary * elec_2015
gen byte post_elec        = post * elec_2015
label variable post_gp_landless "Govt primary X 2018 X landless"
label variable post_gp_elec     "Govt primary X 2018 X electricity 2015"

eststo h1: reghdfe any_mfs `groups' post_gp_landless post_landless `controls', `did_fe'
eststo h2: reghdfe any_mfs `groups' post_gp_elec post_elec `controls', `did_fe'

** Figure A2. effect for landless and landed, unelectrified and electrified households
local i = 0
foreach g in "landless == 1" "landless == 0" "elec_2015 == 0" "elec_2015 == 1" {
    local ++i
    eststo g`i': reghdfe any_mfs `groups' `controls' if `g', `did_fe'
}

** Table A5. other fixed effects, controls and clustering
eststo alt1: reghdfe any_mfs `groups' `controls', absorb(a01 round) vce(cluster village_id)
eststo alt2: reghdfe any_mfs `groups' `controls', absorb(a01 div_id#round) vce(cluster village_id)
eststo alt3: reghdfe any_mfs `groups', `did_fe'
eststo alt4: reghdfe any_mfs `groups' `controls', absorb(a01 village_id#round) vce(cluster a01)

** Table A6. dropping one division at a time
levelsof div_id, local(div_ids)
foreach d of local div_ids {
    eststo lodo_`d': reghdfe any_mfs `groups' `controls' if div_id != `d', `did_fe'
}

foreach m in h1 h2 g1 g2 g3 g4 alt1 alt2 alt3 alt4 {
    estimates restore `m'
    summarize any_mfs if e(sample) & round == 2, meanonly
    estadd scalar base_mean = r(mean)
    estimates save "$data/est_`m'", replace
}
foreach d of local div_ids {
    estimates restore lodo_`d'
    summarize any_mfs if e(sample) & round == 2, meanonly
    estadd scalar base_mean = r(mean)
    estimates save "$data/est_lodo_`d'", replace
}

** Table A3. balance in 2015 between treated and other households
foreach y in any_mfs any_phone n_phones electricity land_owned_2015 has_migrant {
    reghdfe `y' has_govt_primary if round == 2, absorb(village_id) vce(cluster village_id)
    estimates save "$data/est_bal_`y'", replace
}

** Table A1. pre-trend in phone ownership from 2011 to 2015
use a01 q_20 using "$q_r1", clear
gen round = 1
append using "$q_r2", keep(a01 q_20)
replace round = 2 if missing(round)
keep if a01 == floor(a01)
merge m:1 a01 using "$a_r1", keepusing(vcode_n hh_type) keep(match) nogenerate
keep if hh_type == 2
merge m:1 a01 using "$data/pupils_2018.dta", keep(master match) nogenerate
foreach v in has_govt_primary has_nongovt_primary {
    replace `v' = 0 if missing(`v')
}
gen n_phones       = min(q_20, 10) if !missing(q_20)
gen any_phone      = n_phones > 0 if !missing(n_phones)
gen byte pre_govt    = (round == 2) * has_govt_primary
gen byte pre_nongovt = (round == 2) * has_nongovt_primary
label variable pre_govt    "Govt primary pupil X 2015"
label variable pre_nongovt "Non-govt primary pupil X 2015"

foreach y in any_phone n_phones {
    reghdfe `y' pre_govt pre_nongovt, absorb(a01 vcode_n#round) vce(cluster vcode_n)
    estimates save "$data/est_pre_`y'", replace
}

** Figure A1 data. phone ownership over three rounds by pupil group
use a01 q_20 using "$q_r1", clear
gen round = 1
append using "$q_r2", keep(a01 q_20)
replace round = 2 if missing(round)
append using "$q_r3", keep(a01 q_20)
replace round = 3 if missing(round)
keep if a01 == floor(a01)

preserve
use a01 pupil_group using "$data/stipend_panel.dta", clear
duplicates drop
save "$data/pupil_groups.dta", replace
restore

merge m:1 a01 using "$data/pupil_groups.dta", keep(match) nogenerate
gen any_phone = q_20 > 0 if !missing(q_20)
save "$data/phones_three_rounds.dta", replace
