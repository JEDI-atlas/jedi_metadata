# jedi_metadata

Pre-processing steps to retrieve projects metadata, quality bins (and primers?)

# Input
Tabulated-separated file (.tsv) containing a column of project IDs and a column of corresponding study IDs (in that order).  
If there is more than one project in the same study, the study ID must be repeated for each project in it.  

# Outputs
For every study:    
- **ena_run_metadata.tsv**:  
  Rows are runs (run_accession from ENA). Columns are metadata on these runs:  
  - sample_accession: SAMEAxxxxxx / SAMNxxxxxx (IDs from ENA or SRA)
  - Run_ID:  SAMEAxxxxxx_n / SAMNxxxxxx_n  ; n=1;N where N is the number of runs for the sample
  - N_runs: N
  - Run_accession: SRRxxxxxx / ERRxxxxxx
  - Experiment_accession: SRXxxxxxx / ERXxxxxxx
  - Instrument_platform: sequencing platform
  - Instrument_model: model of the sequencing technology
  - Library_strategy: must be amplicon
  - Library_source: must be genomic
  - Library_selection: must be PCR
  - Library_layout: must be PAIRED (no single)
  - Base_count: number of bases in the run
  - Read_count: number of reads in the run
  - Group: integer indicating to which group the run belongs. One group for each instrument model used in the study. Group numbers can't be compared between studies. This is meant to facilitate the separation of runs depending on the quality bins, which is useful for ampliseq. See [meta-workflow](https://github.com/li0ni0/jedi_meta-workflow)   


- **ena_sample_metadata.tsv**:
  Rows are samples. There are 35 columns of metadata on the samples:  
  - (sample_accession)
  - Accession: SAMEAxxxxxx / SAMNxxxxxx
  - Sample_type 
  - Sample_source
  - Collection_date
  - Latitude_degN
  - Longitude_degE
  - Country
  - Location
  - Depth_below_surface_m
  - Elevation_m
  - Temperature_degC
  - Salinity_psu
  - Host_age_years
  - Host_sex
  - Host_ethnicity
  - Host_weight_kg
  - Host_height_cm
  - Host_BMI
  - Oxygen_mgL
  - pH
  - Phosphate_mgL
  - Nitrate_mgL
  - DOC_mgL
  - POC_mgL
  - Silicate_mgL
  - Chlorophyll_a_ugL
  - Fluorescence
  - Size_fraction_min_microm
  - Size_fraction_max_microm
  - ENA_env_broad_scale
  - ENA_env_local_scale
  - ENA_env_medium
  - ENA_sample_alias
  - ENA_sample_title

- **params_ampliseq_g<group_number>.yaml**:  
  one ampliseq parameter file per group (see column Group ena_run_metadata.tsv)  


# Steps
1. Get the metadata (samples, runs)  
2. Form groups depending on quality bins -> ampliseq parameters and subfolders  
    Inside a project, different sequencing technologies with different type of binned qualities might have been used. When inferring ASVs with ampliseq, DADA2’s error model uses these quality scores. To set the quality bins appropriately (in ampliseq parameters), we retrieve the sequencing instrument model and creates groups when all the runs don't have the same quality bins inside of a study. 
3. Add one parameter file per group in the studies folders 
