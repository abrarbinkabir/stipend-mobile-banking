**==============================================================================
** 03_tables_figures.do
** Building the main and appendix tables and figures from the saved estimates
**==============================================================================


**-------------------- Saved estimates --------------------

** loading every saved model under its own name
eststo clear
local est_files : dir "$data" files "est_*.ster"
foreach f of local est_files {
    local name = subinstr(subinstr("`f'", "est_", "", 1), ".ster", "", 1)
    estimates use "$data/`f'"
    eststo `name'
}


**-------------------- Main tables --------------------

local table_options b(3) se(3) star(* 0.10 ** 0.05 *** 0.01) label booktabs ///
    nonotes compress replace

use "$data/stipend_panel.dta", clear

** Table 1. baseline 2015 means by pupil group
local sum_vars any_mfs bkash other_mfs any_phone n_phones electricity land_owned_2015 has_migrant
forvalues g = 1/3 {
    eststo sum_`g': estpost summarize `sum_vars' if round == 2 & pupil_group == `g'
}
esttab sum_1 sum_2 sum_3 using "$tables/tab1_baseline_means.tex", ///
    cells(mean(fmt(3)) sd(fmt(3) par)) label booktabs nonumbers replace ///
    mtitles("Govt primary" "Non-govt primary" "No primary pupil")

** Table 2. main difference-in-differences
esttab m1 m2 m3 m4 using "$tables/tab2_main_did.tex", `table_options' ///
    keep(post_govt_primary post_nongovt_primary post_govt_secondary) nomtitles ///
    mgroups("Any mobile banking" "bKash" "Other provider", pattern(1 0 1 1)) ///
    stats(base_mean N, labels("2015 mean" "Observations") fmt(3 %9.0fc))

** Table 3. robustness of the main effect
esttab r1 r2 r3 r4 r5 using "$tables/tab3_robustness.tex", `table_options' ///
    keep(post_dose post_stipend post_govt_primary) ///
    mtitles("Dose" "Stipend receipt" "Primary-pupil households" "Phone in both rounds" "Wealth trends") ///
    stats(base_mean N, labels("2015 mean" "Observations") fmt(3 %9.0fc))

** Table 4. women's phone use, remittances and savings
esttab x1 x2 x3 x4 x5 x6 using "$tables/tab4_other_outcomes.tex", `table_options' ///
    keep(post_govt_primary) ///
    mtitles("Woman owns phone" "Woman uses phone for money" "Any remittance" ///
    "Remittance by mobile" "Log remittance" "Any savings") ///
    stats(base_mean N, labels("2015 mean" "Observations") fmt(3 %9.0fc))

** Table 5. dose response by number of government primary pupils and stipend receivers
esttab dose dose_int nstip using "$tables/tab5_dose_response.tex", `table_options' ///
    keep(post_n1 post_n2 post_n3 post_dose post_nstip) ///
    coeflabels(post_n1 "1 govt primary pupil X 2018" post_n2 "2 govt primary pupils X 2018" ///
    post_n3 "3+ govt primary pupils X 2018") ///
    mtitles("Pupil count groups" "Pupil households only" "Stipend receivers") ///
    stats(base_mean N, labels("2015 mean" "Observations") fmt(3 %9.0fc))


**-------------------- Main figures --------------------

** setting the graph font to match the paper
graph set window fontface "CMU Sans Serif"

local graph_style graphregion(color(white)) plotregion(color(white)) ///
    ylabel(, angle(horizontal) grid glcolor(gs14)) legend(region(lcolor(white)))

** Figure 1. mobile banking use by pupil group and round
preserve
collapse (mean) mfs_mean = any_mfs (sd) mfs_sd = any_mfs (count) mfs_n = any_mfs, ///
    by(pupil_group round)
gen hi = mfs_mean + 1.96 * mfs_sd / sqrt(mfs_n)
gen lo = mfs_mean - 1.96 * mfs_sd / sqrt(mfs_n)
gen x = (pupil_group - 1) * 3 + (round == 3)
twoway (bar mfs_mean x if round == 2, barwidth(0.9) color(gs10)) ///
       (bar mfs_mean x if round == 3, barwidth(0.9) color(navy)) ///
       (rcap hi lo x, lcolor(black)), ///
    xlabel(0.5 "Govt primary pupil" 3.5 "Non-govt primary only" 6.5 "No primary pupil", noticks) ///
    xtitle("") ytitle("Share using mobile banking", margin(r=2)) ///
    legend(order(1 "2015" 2 "2018-19") rows(1) position(6)) `graph_style'
graph export "$figures/fig1_mfs_by_group.png", replace width(2400)
restore

** Figure 2. treated group against the two placebo groups
coefplot m2, keep(post_govt_primary post_nongovt_primary post_govt_secondary) ///
    vertical yline(0, lcolor(gs8)) ciopts(recast(rcap) lcolor(navy)) mcolor(navy) ///
    coeflabels(post_govt_primary = "Govt primary" post_nongovt_primary = "Non-govt primary" ///
    post_govt_secondary = "Govt secondary") ytitle("Change 2015 to 2018-19", margin(r=2)) legend(off) `graph_style'
graph export "$figures/fig2_did_placebos.png", replace width(2400)

** Figure 3. change in mobile banking by number of government primary pupils
preserve
gen pupils_cat = min(n_govt_primary, 3)
collapse (mean) any_mfs, by(pupils_cat round)
reshape wide any_mfs, i(pupils_cat) j(round)
gen mfs_change = any_mfs3 - any_mfs2
graph bar (asis) mfs_change, over(pupils_cat, relabel(1 "None" 2 "1" 3 "2" 4 "3 or more")) ///
    bar(1, color(navy)) blabel(bar, format(%4.2f)) ///
    ytitle("Change in share using mobile banking, 2015 to 2018-19", margin(r=2)) ///
    b1title("Government primary pupils in the household", margin(t=3)) `graph_style'
graph export "$figures/fig3_mfs_change_by_pupils.png", replace width(2400)
restore

** Figure 4. adopting, keeping and dropping mobile banking by pupil group
preserve
keep a01 round any_mfs pupil_group
reshape wide any_mfs, i(a01) j(round)
gen byte path_never  = any_mfs2 == 0 & any_mfs3 == 0
gen byte path_adopt  = any_mfs2 == 0 & any_mfs3 == 1
gen byte path_drop   = any_mfs2 == 1 & any_mfs3 == 0
gen byte path_always = any_mfs2 == 1 & any_mfs3 == 1
graph hbar (mean) path_never path_adopt path_drop path_always, over(pupil_group, label(labsize(medsmall))) stack ///
    bar(1, color(gs13)) bar(2, color(navy)) bar(3, color(maroon)) bar(4, color(forest_green)) ///
    ytitle("Share of households", margin(t=3)) ///
    legend(order(1 "Never used" 2 "Started using" 3 "Stopped using" 4 "Used in both rounds") ///
    rows(2) position(6) size(small)) `graph_style' ///
    graphregion(color(white) margin(l=02))
graph export "$figures/fig4_mfs_transitions.png", replace width(2400)
restore


**-------------------- Appendix tables --------------------

** Table A1. pre-trend in phone ownership from 2011 to 2015
esttab pre_any_phone pre_n_phones using "$tables/tabA1_pretrend_phones.tex", `table_options' ///
    coeflabels(pre_govt "Govt primary pupil X 2015" pre_nongovt "Non-govt primary pupil X 2015") ///
    mtitles("Owns a phone" "Number of phones") stats(N, labels("Observations") fmt(%9.0fc))

** Table A2. heterogeneity by land and electricity
esttab h1 h2 using "$tables/tabA2_heterogeneity.tex", `table_options' ///
    keep(post_govt_primary post_gp_landless post_gp_elec) mtitles("Landless" "Electricity") ///
    coeflabels(post_gp_landless "Govt primary X 2018 X landless" ///
    post_gp_elec "Govt primary X 2018 X electricity 2015") ///
    stats(base_mean N, labels("2015 mean" "Observations") fmt(3 %9.0fc))

** Table A3. balance in 2015 between treated and other households
esttab bal_any_mfs bal_any_phone bal_n_phones bal_electricity bal_land_owned_2015 bal_has_migrant ///
    using "$tables/tabA3_balance_2015.tex", `table_options' keep(has_govt_primary) ///
    mtitles("Mobile banking" "Phone" "No. phones" "Electricity" "Land" "Migrant") ///
    stats(N, labels("Observations") fmt(%9.0fc))

** Table A4. stipend receipt among pupils by school type and level in 2018
preserve
use "$data/pupils_child_2018.dta", clear
eststo cover: estpost tabstat stipend_child, by(school_level) statistics(mean n) columns(statistics)
esttab cover using "$tables/tabA4_stipend_coverage.tex", cells("mean(fmt(3)) count(fmt(0))") ///
    booktabs nonumbers noobs replace collabels("Share with stipend" "Pupils")
restore

** Table A5. other fixed effects, controls and clustering
esttab m2 alt1 alt2 alt3 alt4 using "$tables/tabA5_other_specifications.tex", `table_options' ///
    keep(post_govt_primary post_nongovt_primary post_govt_secondary) ///
    mtitles("Main" "Round FE" "Division by round FE" "No controls" "Household clusters") ///
    stats(base_mean N, labels("2015 mean" "Observations") fmt(3 %9.0fc))

** Table A6. dropping one division at a time
levelsof div_id, local(div_ids)
local lodo_models
foreach d of local div_ids {
    local lodo_models `lodo_models' lodo_`d'
}
levelsof div_name, local(div_names)
local lodo_titles
foreach d of local div_names {
    local lodo_titles `"`lodo_titles' "No `d'""'
}
esttab `lodo_models' using "$tables/tabA6_drop_one_division.tex", `table_options' ///
    keep(post_govt_primary) mtitles(`lodo_titles') ///
    stats(base_mean N, labels("2015 mean" "Observations") fmt(3 %9.0fc))

** Table A7. outcome means by round for treated and other households
local mean_vars any_mfs bkash other_mfs any_phone n_phones electricity woman_owns_phone ///
    woman_phone_fin any_remit remit_mobile remit_amount any_savings savings
eststo mean_t2: estpost summarize `mean_vars' if round == 2 & has_govt_primary == 1
eststo mean_t3: estpost summarize `mean_vars' if round == 3 & has_govt_primary == 1
eststo mean_c2: estpost summarize `mean_vars' if round == 2 & has_govt_primary == 0
eststo mean_c3: estpost summarize `mean_vars' if round == 3 & has_govt_primary == 0
esttab mean_t2 mean_t3 mean_c2 mean_c3 using "$tables/tabA7_means_by_round.tex", ///
    cells(mean(fmt(3))) label booktabs nonumbers replace ///
    mgroups("Govt primary pupil" "Other households", pattern(1 0 1 0)) ///
    mtitles("2015" "2018-19" "2015" "2018-19")

** Table A8. phones and electricity as outcomes
esttab ph1 ph2 ph3 using "$tables/tabA8_phones_electricity.tex", `table_options' ///
    keep(post_govt_primary post_nongovt_primary post_govt_secondary) ///
    mtitles("Owns a phone" "Number of phones" "Electricity") ///
    stats(base_mean N, labels("2015 mean" "Observations") fmt(3 %9.0fc))


**-------------------- Appendix figures --------------------

** Figure A1. phone ownership over three rounds by pupil group
use "$data/phones_three_rounds.dta", clear
collapse (mean) any_phone, by(pupil_group round)
twoway (connected any_phone round if pupil_group == 1, lcolor(navy) mcolor(navy)) ///
       (connected any_phone round if pupil_group == 2, lcolor(maroon) mcolor(maroon)) ///
       (connected any_phone round if pupil_group == 3, lcolor(gs8) mcolor(gs8)), ///
    xlabel(1 "2011-12" 2 "2015" 3 "2018-19") xtitle("") ytitle("Share owning a phone", margin(r=2)) ///
    legend(order(1 "Govt primary pupil" 2 "Non-govt primary only" 3 "No primary pupil") ///
    rows(1) position(6)) `graph_style'
graph export "$figures/figA1_phones_three_rounds.png", replace width(2400)

** Figure A2. effect for landless and landed, unelectrified and electrified households
coefplot (g1, label("Landless")) (g2, label("Owns 50+ decimals")) ///
         (g3, label("No electricity 2015")) (g4, label("Electricity 2015")), ///
    keep(post_govt_primary) vertical yline(0, lcolor(gs8)) ciopts(recast(rcap)) ///
    coeflabels(post_govt_primary = " ") ytitle("Effect on any mobile banking", margin(r=2)) ///
    legend(rows(2) position(6)) `graph_style'
graph export "$figures/figA2_heterogeneity.png", replace width(2400)

** Figure A3. distribution of phones per household by round
use "$data/stipend_panel.dta", clear
twoway (histogram n_phones if round == 2, discrete percent color(gs10%60)) ///
       (histogram n_phones if round == 3, discrete percent color(navy%60)), ///
    xtitle("Working mobile phones", margin(t=3)) ytitle("Percent of households", margin(r=2)) ///
    legend(order(1 "2015" 2 "2018-19") rows(1) position(6)) `graph_style'
graph export "$figures/figA3_phones_distribution.png", replace width(2400)

** Figure A4. mobile banking use by division and round
graph hbar (mean) any_mfs, over(round, relabel(1 "2015" 2 "2018-19")) ///
    over(div_name, sort(1) descending) asyvars bar(1, color(gs10)) bar(2, color(navy)) ///
    ytitle("Share using mobile banking", margin(t=3)) legend(rows(1) position(6)) `graph_style'
graph export "$figures/figA4_mfs_by_division.png", replace width(2400)

** Figure A5. remittances received by round, treated against other households
use "$data/stipend_panel.dta", clear
keep if remit_amount > 0
twoway (kdensity log_remit if round == 2 & has_govt_primary == 1, lcolor(navy) lpattern(dash)) ///
       (kdensity log_remit if round == 3 & has_govt_primary == 1, lcolor(navy)) ///
       (kdensity log_remit if round == 2 & has_govt_primary == 0, lcolor(gs8) lpattern(dash)) ///
       (kdensity log_remit if round == 3 & has_govt_primary == 0, lcolor(gs8)), ///
    xtitle("Log remittances received, Tk", margin(t=3)) ytitle("Density", margin(r=2)) ///
    legend(order(1 "Govt primary, 2015" 2 "Govt primary, 2018-19" 3 "Others, 2015" ///
    4 "Others, 2018-19") rows(2) position(6)) `graph_style'
graph export "$figures/figA5_remittance_density.png", replace width(2400)

** Figure A6. stipend receipt by class in 2018, government against non-government schools
use "$data/pupils_child_2018.dta", clear
keep if govt_school | nongovt_school
collapse (mean) stipend_child, by(class_2018 govt_school)
twoway (connected stipend_child class_2018 if govt_school == 1, lcolor(navy) mcolor(navy)) ///
       (connected stipend_child class_2018 if govt_school == 0, lcolor(maroon) mcolor(maroon) ///
       msymbol(triangle)), ///
    xlabel(1(1)12) xtitle("Class attended in 2018", margin(t=3)) ytitle("Share of pupils receiving a stipend", margin(r=2)) ///
    legend(order(1 "Government school" 2 "Non-government school") rows(1) position(6)) `graph_style'
graph export "$figures/figA6_stipend_by_class.png", replace width(2400)

** Figure A7. which provider households use, by group and round
use "$data/stipend_panel.dta", clear
graph bar (mean) bkash other_mfs, over(round, relabel(1 "2015" 2 "2018-19")) ///
    over(pupil_group, label(labsize(small))) ///
    bar(1, color(navy)) bar(2, color(maroon)) ///
    legend(order(1 "bKash" 2 "Other incl. SureCash") rows(1) position(6)) ///
    ytitle("Share of households", margin(r=2)) `graph_style'
graph export "$figures/figA7_provider_mix.png", replace width(2400)
