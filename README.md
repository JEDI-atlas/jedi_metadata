# jedi_metadata

Pre-processing steps to retrieve projects metadata, quality bins (and primers?)

# Input
Tabulated separated file (.tsv) containing a column of project IDs (and a column of corresponding study IDs).  
If there is more than one project in the same study, the study ID must be repeated for each project in it.  

# Output
For every study/subproject  
Metadata:  
- on the runs (instrument_model, ...) **ena_run_metadata.tsv**   
- on the samples (geographic, chemical info, ...) **ena_sample_metadata.tsv**  
- ampliseq parameter file **ampliseq_params.yaml**  

# Steps
1. Get the metadata (samples, runs)  
2. Form subgroups depending on quality bins -> ampliseq parameters and subfolders  
    Inside a project, different sequencing technologies with different type of binned qualities might have been used. When inferring ASVs with ampliseq, DADA2’s error model uses these quality scores. To set the quality bins appropriately (in ampliseq parameters), we retrieve the sequencing instrument model and creates subgroups when all the runs don't have the same quality bins inside of a study. 
3. Samplesheets ready for main jedi workflow (run accession or other fetchngs accepted ID)  
