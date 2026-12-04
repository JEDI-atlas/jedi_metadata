# JEDI metadata

This pipeline retrieves metadata available on the *ENA* public database and associated to metabarcoding data produced with "JEDI", the universal primers 515F-Y (5'-GTGYCAGCMGCCGCGGTAA) and 926R (5'-CCGYCAATTYMTTTRAGTTT) [(Parada, Needham, & Fuhrman, 2016)](https://pubmed.ncbi.nlm.nih.gov/26271760/). It is associated with this [meta-workflow](https://github.com/JEDI-atlas/meta-workflow), also available on github.

<p align="center">
    <img src="doc/metadata.excalidraw.png" alt="Metadata pipeline flowchart">
    <br>
    <em>Metadata workflow with one study. It is usually used for many studies simultaneously.</em>
</p>

A study corresponds to one or more publicly available datasets of metabarcoding data, with an associated scientific publication so that the link can be made between the data and their authors.  

The DNA must have been amplified with the universal primers 515F-Y (5'-GTGYCAGCMGCCGCGGTAA) and 926R (5'-CCGYCAATTYMTTTRAGTTT) [(Parada, Needham, & Fuhrman, 2016)](https://pubmed.ncbi.nlm.nih.gov/26271760/), which targets the V4-V5 region of the small subunit rRNA gene and which allows the amplification of 16S rRNA (_Bacteria, Archaea_) as well as 18S rRNA (_Eukaryota_). The interest of a single, universal pair of primers is to have comparable data covering all the domains of life.  

Only data published on [ENA](https://www.ebi.ac.uk/ena/browser/), [NCBI](https://www.ncbi.nlm.nih.gov/) or [DDBJ](https://www.ddbj.nig.ac.jp/index-e.html), i.e. with a bioproject ID, are fetched.   

The pipeline gets the metadata available for every samples and every runs of the projects listed in the input.  
Moreover, if coordinates are given without an associated country or location, the pipeline adds them.   

The outputs are versioned on this github and pull-requests can be made for manual curation of the data.  

## Usage

```
sbatch scripts/main.sh
```


## Inputs

To run the pipeline and get the metadata, the inputs must be:  

-  **input/params_ampliseq.yaml**: a template of nf-core ampliseq parameters  

-  **studies.tsv**: a tabulated-separated file containing the fields
    - study ID
    - associated project IDs

If there is more than one project in the same study, the study ID must be repeated for each project in it.  
The study IDs correspond to the first four letters of the first author of the paper, followed by -1, -2, ... in case this author published more than one study that could be analysed by the meta-workflow.  

Example:  
**StudyID  ProjectID**  
ABCD-1    PRJEB123456   
ABCD-1    PRJEB789123  
AZER-1    PRJNA123678  


Another table "**studies_info.tsv**" is available in the **input** folder of the github repository, with the columns:  
  - study ID
  - associated project ID
  - the links to the published paper to which the study refers  
  - Optional notes, explaining why some projects are removed or other relevant information.  

The input file **studies_info.tsv** is versioned to make the link between made up studies names, the bio project accession IDs and the published papers.  
This table is meant to evolve, with more and more studies listed. When a study is removed from the analysis, its output is removed from the github repository but it stays in this table to keep track of what was already considered.  

Example:  
| StudyID | ProjectID | Manuscript | Notes |  
| ------ | -------- | ----------- | --- |
| ABCD-1 | PRJEB123 | _doi_link1_ | ... |
| ABCD-1 | PRJEB789 | _doi_link1_ | ... |
| AZER-1 | PRJNA123 | _doi_link2_ | ... |


## Outputs

The outputs of this pipeline are used as input for the [meta-workflow](https://github.com/JEDI-atlas/meta-workflow).  

For every study the following files are produced and versioned in the github:    

- **params_ampliseq_G<group_number>.yaml**:  
  One ampliseq parameters file per group (see column Group ena_run_metadata.tsv below).  
  The workflow creates one parameter file per group but they need to be modified manually.   
  The pipeline [nf-core ampliseq](https://nf-co.re/ampliseq/3.0.0/) is the core part of the meta-workflow, see its [documentation](https://github.com/JEDI-atlas/meta-workflow) for more information.  

- **ena_run_metadata.tsv**:  
  Rows are runs (run_accession from ENA). Columns are metadata on these runs:  
  - Accession: SAMEAxxxxxx / SAMNxxxxxx (IDs from ENA or SRA)
  - Run_ID:  SAMEAxxxxxx_n / SAMNxxxxxx_n  ; n=1;N where N is the number of runs for the sample
  - N_runs: N
  - Run_accession: SRRxxxxxx / ERRxxxxxx
  - Experiment_accession: SRXxxxxxx / ERXxxxxxx
  - Instrument_platform: sequencing platform
  - Instrument_model: model of the sequencing technology
  - Library_strategy: must be amplicon
  - Library_source: must be genomic
  - Library_selection: must be PCR
  - Library_layout: must be PAIRED (not single)
  - Base_count: number of bases in the run
  - Read_count: number of reads in the run
  - Group: integer indicating to which group the run belongs. One group for each instrument model used in the study. Group numbers can't be compared between studies. This is meant to facilitate the separation of runs depending on the quality bins, which is useful for the nf-core ampliseq pipeline. See [meta-workflow](https://github.com/JEDI-atlas/meta-workflow).   


- **ena_sample_metadata.tsv**:
  Rows are samples. There are 35 columns of metadata on the samples:  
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


# References

**Universal primers**
Parada AE, Needham DM, Fuhrman JA. Every base matters: assessing small subunit rRNA primers for marine microbiomes with mock communities, time series and global field samples. Environ Microbiol. 2016 May;18(5):1403-14. doi: 10.1111/1462-2920.13023. Epub 2015 Oct 14. PMID: 26271760.

**meta-workflow**  
https://github.com/JEDI-atlas/meta-workflow  

**nf-core ampliseq**  
doi: 10.5281/zenodo.1493841  
