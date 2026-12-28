# Mobile Stipend Payments and Mobile Banking Use among Rural Households in Bangladesh

In 2017, Bangladesh moved payment of the Primary Education Stipend to mothers' mobile wallets. This paper tests whether the change raised mobile banking use among rural households with a child in a government primary school. A difference-in-differences design compares them with other households in the same village in the 2015 and 2018-19 rounds of the Bangladesh Integrated Household Survey.

## Structure

```
stipend-mobile-banking/
├── README.md
├── .gitignore
├── code/
│   ├── stata/
│   │   ├── 01_run_all.do          # sets folders, runs everything
│   │   ├── 02_main.do             # cleans data, runs regressions
│   │   └── 03_tables_figures.do   # builds tables and figures
│   └── python/
│       ├── 01_run_all.ipynb       # sets folders, runs everything
│       ├── 02_main.ipynb          # cleans data, runs regressions
│       └── 03_tables_figures.ipynb  # builds tables and figures
├── input/
│   ├── round1/                    # BIHS 2011-12 files
│   ├── round2/                    # BIHS 2015 files
│   └── round3/                    # BIHS 2018-19 files
└── output/
    ├── data/                      # cleaned data and estimates
    ├── tables/                    # LaTeX tables
    ├── figures/                   # PNG figures
    └── logs/                      # Stata log
```

## Requirements

Stata 17 or later with these packages from SSC:

```stata
ssc install reghdfe
ssc install ftools
ssc install estout
ssc install coefplot
```

The Stata graphs use the CMU Sans Serif font. Install the font, or change the `graph set window fontface` line in `03_tables_figures.do`.

The Python version needs Python 3.10 or later and Jupyter, with these packages:

```
pip install pandas numpy matplotlib scipy pyfixest jupyter
```

## Data

The paper uses the Bangladesh Integrated Household Survey (BIHS), available from the IFPRI Dataverse (https://dataverse.harvard.edu/dataverse/IFPRI). The survey files are not shared here. Place these files in the `input` folders and keep the original file names.

`input/round1/`
- `001_mod_a_male.dta`  household identification
- `035_mod_q_male.dta`  phones and electricity

`input/round2/`
- `001_r2_mod_a_male.dta`  household identification
- `012_r2_mod_e_male.dta`  savings
- `014_r2_mod_g_male.dta`  land
- `047_r2_mod_q_male.dta`  phones and mobile banking
- `054_r2_mod_v2_male.dta`  remittances
- `108_r2_weai_ind_mod_we7_female.dta`  women's phone use

`input/round3/`
- `010_bihs_r3_male_mod_b1.dta`  household roster
- `011_bihs_r3_male_mod_b2.dta`  schooling
- `017_bihs_r3_male_mod_e.dta`  savings
- `063_bihs_r3_male_mod_q.dta`  phones and mobile banking
- `072_bihs_r3_male_mod_v1.dta`  migration
- `073_bihs_r3_male_mod_v2.dta`  remittances
- `138_bihs_r3_female_weai_ind_mod_we7b.dta`  women's phone use

Set the `root` folder at the top of `01_run_all` before running the paper's code.
