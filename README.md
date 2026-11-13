# jedi_metadata

Pre-processing steps to retrieve projects metadata, quality bins (and primers?)

# Input
Tabulated-separated file (.tsv) containing a column of project IDs and a column of corresponding study IDs (in that order).  
If there is more than one project in the same study, the study ID must be repeated for each project in it.  

# Outputs
For every study:    
Metadata:  
- on the runs, rows are runs (run_accession) (instrument_model, Group, ...) **ena_run_metadata.tsv**   
The Group column indicates in which sequencing technoogy group the run is. This is meant to facilitate the separation of runs depending on quality bins, which is useful for ampliseq.  
- on the samples, rows are samples (sample_accession, potentially less line than ena_run_metadata.tsv) (geographic, chemical info, ...) **ena_sample_metadata.tsv**  
- one ampliseq parameter file per group **params_ampliseq_g<group_number>.yaml**  


# Steps
1. Get the metadata (samples, runs)  
2. Form groups depending on quality bins -> ampliseq parameters and subfolders  
    Inside a project, different sequencing technologies with different type of binned qualities might have been used. When inferring ASVs with ampliseq, DADA2’s error model uses these quality scores. To set the quality bins appropriately (in ampliseq parameters), we retrieve the sequencing instrument model and creates groups when all the runs don't have the same quality bins inside of a study. 
3. Add one parameter file per group in the studies folders 
