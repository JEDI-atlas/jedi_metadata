# jedi_metadata

Pipeline to retrieve metadata associated to metabarcoding data produced with "JEDI", the universal primers (5'-GTGYCAGCMGCCGCGGTAA-3' and 926R (5'-CCGYCAATTYMTTTRAGTTT-3') [(Parada, Needham, & Fuhrman, 2016)](https://pubmed.ncbi.nlm.nih.gov/26271760/), targeting the V4-V5 region of the SSU rRNA gene.  

Metadata available on ENA public database are fetched for every samples and runs of every projects listed in the input.  
The country and a more precise location are deduced from the coordinates if they are not given but coordinates exist and added to the sample metadata.  


![metadata pipeline flow chart](doc/metadata.excalidraw.png)

# Input
Tabulated-separated file (.tsv) containing the fields project IDs,corresponding study IDs and the links to the published paper to which the study refers (in that order).  
If there is more than one project in the same study, the study ID and manuscript link must be repeated for each project in it.  
The input file **studies_traceability.tsv** is versioned to make the link between made up studies names, the bio project accession IDs and the published papers.  

Example:  
**ProjectID    StudyID  Manuscript  Notes**  
PRJEB123456  ABCD-1  __doi_link1__    ...  
PRJEB789123  ABCD-1  __doi_link1__    ...
PRJNA123678  AZER-1  __doi_link2__    ...


# Outputs
The outputs are versioned.  
 
For every study the following files are produced:    

- **params_ampliseq_G<group_number>.yaml**:  
  One ampliseq parameter file per group (see column Group ena_run_metadata.tsv)  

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


## References

## Universal primers
Parada AE, Needham DM, Fuhrman JA. Every base matters: assessing small subunit rRNA primers for marine microbiomes with mock communities, time series and global field samples. Environ Microbiol. 2016 May;18(5):1403-14. doi: 10.1111/1462-2920.13023. Epub 2015 Oct 14. PMID: 26271760.

