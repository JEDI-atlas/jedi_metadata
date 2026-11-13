# jedi_metadata

Pre-processing steps to retrieve projects metadata, quality bins (and primers?)

# Input
Tabulated-separated file (.tsv) containing a column of project IDs and a column of corresponding study IDs.  
If there is more than one project in the same study, the study ID must be repeated for each project in it.  

# Output
For every study:    
Metadata:  
- on the runs, rows are runs (run_accession) (instrument_model, Group, ...) **ena_run_metadata.tsv**   
The Group column indicates in which sequencing technoogy group the run is. This is meant to facilitate the separation of runs depending on quality bins, which is useful for ampliseq.  
- on the samples, rows are samples (sample_accession, potentially less line than ena_run_metadata.tsv) (geographic, chemical info, ...) **ena_sample_metadata.tsv**  
- ampliseq parameter file **params_ampliseq.yaml**  

Input for the jedi workflow:  
- samplesheet of runs accession in the format accepted by fetchngs  

# Steps
1. Make the samplesheet of runs accession for the jedi meta-workflow
2. Get the metadata (samples, runs)  
3. Form subgroups depending on quality bins -> ampliseq parameters and subfolders  
    Inside a project, different sequencing technologies with different type of binned qualities might have been used. When inferring ASVs with ampliseq, DADA2’s error model uses these quality scores. To set the quality bins appropriately (in ampliseq parameters), we retrieve the sequencing instrument model and creates subgroups when all the runs don't have the same quality bins inside of a study. 
4. Samplesheets ready for main jedi workflow (run accession or other fetchngs accepted ID)  
