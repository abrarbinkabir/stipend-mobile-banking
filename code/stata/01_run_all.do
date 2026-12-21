**==============================================================================
** 01_run_all.do
** Digital stipend payments and household mobile banking, runs the whole project
** Input   BIHS 2011-12, 2015 and 2018-19 module files in input/round1 to round3
** Output  analysis data and saved estimates in output/data, tables in output/tables,
**         figures in output/figures and the log in output/logs
**==============================================================================


**-------------------- Setup --------------------

version 17
clear all
capture log close

** setting project folders
global root    "C:/path/to/folder"
global code    "$root/code/stata"
global input   "$root/input"
global data    "$root/output/data"
global tables  "$root/output/tables"
global figures "$root/output/figures"
global logs    "$root/output/logs"

** naming the BIHS module files used in the project
global a_r1       "$input/round1/001_mod_a_male.dta"
global q_r1       "$input/round1/035_mod_q_male.dta"
global a_r2       "$input/round2/001_r2_mod_a_male.dta"
global q_r2       "$input/round2/047_r2_mod_q_male.dta"
global land_r2    "$input/round2/014_r2_mod_g_male.dta"
global women_r2   "$input/round2/108_r2_weai_ind_mod_we7_female.dta"
global remit_r2   "$input/round2/054_r2_mod_v2_male.dta"
global saving_r2  "$input/round2/012_r2_mod_e_male.dta"
global roster_r3  "$input/round3/010_bihs_r3_male_mod_b1.dta"
global school_r3  "$input/round3/011_bihs_r3_male_mod_b2.dta"
global q_r3       "$input/round3/063_bihs_r3_male_mod_q.dta"
global migrant_r3 "$input/round3/072_bihs_r3_male_mod_v1.dta"
global women_r3   "$input/round3/138_bihs_r3_female_weai_ind_mod_we7b.dta"
global remit_r3   "$input/round3/073_bihs_r3_male_mod_v2.dta"
global saving_r3  "$input/round3/017_bihs_r3_male_mod_e.dta"

** starting the log
log using "$logs/stipend_mobile_banking.log", replace text

** setting the graph scheme
set scheme s2color


**-------------------- Running the project --------------------

do "$code/02_main.do"
do "$code/03_tables_figures.do"

log close
