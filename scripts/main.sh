#!/usr/bin/env bash


# Script to retrieve the metadata of some studies from the studies IDs and their associated project(s).


# Input:
#Tabulated separated file containing a column of project IDs and a column of study IDs.
#If there is more than one project in the same study, the study ID must be repeated for each project in it.

# Outputs, per study: 
#samplesheet for the jedi workflow
#ena_run_metadata.tsv
#ena_sample_metadata.tsv
#params_ampliseq.yaml ???


###########################################
# Retrieve the metadata
###########################################


# Add the column Link to download project information then download the files to biosamples folder
awk -F '\t' -v OFS='\t' '
    NR==1 { print $0, "Link"; next}
    {print $0, "https://www.ebi.ac.uk/ena/portal/api/filereport?accession=" $1 "&result=read_run&format=tsv&fields=sample_accession&limit=0"
    }' input/studies.tsv > input/studies_links.tsv

# Download the biosamples ID (sample_accession and run_accession) from ena ebi 
if [ ! -d "biosamples" ]; then
    mkdir biosamples
    awk -F '\t' 'NR>1 {print $1, $2, $3}' input/studies_links.tsv | xargs -n3 sh -c 'wget -O "biosamples/$2_$1.tsv" "$3"' _ 
fi
#rm input/studies.tsv



# Make input samplesheets - for metadata and main workflows

[ ! -d "input_workflow" ] && mkdir input_workflow

awk -F '\t' 'NR>1 { print $2 }' input/studies_links.tsv | sort -u | \
while read -r study; do
    echo $study
    # Regroup all the biosamples of all the bioprojects listed for the study - files renamed <studyID>.tsv
    find ./biosamples/${study}_*.tsv -exec awk 'NR==1 || FNR!=1' {} + > ./biosamples/${study}.tsv 

    # Retrieve the unique sample accessions for Taylor's scripts (to avoid duplicated lines)
    awk -F '\t' 'NR==1 {print $2} NR>1 { print $2 | "sort -u" }' biosamples/${study}.tsv > biosamples/${study}-sample.tsv
  
    # Make the input samplesheets of the jedi workflow
    awk -F '\t' 'NR>1 {print $1}' biosamples/${study}.tsv > input_workflow/${study}_samplesheet.tsv
    rm biosamples/${study}.tsv

done 

rm biosamples/*_*.tsv



# Download country and location information required by the extract_ena_sample_metadata.py script (run only once)

if [ ! -d "input/geo_info" ]; then
    mkdir input/geo_info
    bash scripts/download_country_and_location_info.sh -o input/geo_info
else
    echo "Country and location information already downloaded in input/geo_info"
fi



# Get the metadata and add group information depending on sequencing technology

module load python/3.12

[ ! -d "output" ] && mkdir output

awk -F '\t' 'NR>1 { print $2 }' input/studies_links.tsv | sort -u | \
while read -r study; do  # for each study

    echo $study

    [ ! -d "output/${study}" ] && mkdir output/${study}

    # Sample metadata retrieval step
    python3 scripts/extract_ena_sample_metadata.py --input biosamples/${study}-sample.tsv \
        --output output/${study}/ena_sample_metadata.tsv \
        --reference-dir input/geo_info --sample-column "sample_accession"

    # Run metadata retrieval step
    #Utiliser ena_sample_metadata comme input pour avoir une table avec toutes les colonnes directement ?
    python3 scripts/extract_ena_run_metadata.py --input biosamples/${study}-sample.tsv \
        --output output/${study}/ena_run_metadata.tsv \
        --sample-column "sample_accession"

    # Add column Group to ena_run_metadata.tsv to indicate which seqtech
    #For now, one group per seq tech but
    #sometimes more than one seq tech in a group
    awk -F'\t' 'BEGIN {OFS="\t"} 
        NR==1 {print $0, "Group"; next} 
        !($7 in map) {map[$7] = ++count}
        {print $0, map[$7]}' output/${study}/ena_run_metadata.tsv > output/${study}/ena_run_metadata_group.tsv


    # Message if more than 2 groups
    nb_group=$(cut -f14 output/${study}/ena_run_metadata_group.tsv | sort -u | wc -l)
    if [ $nb_group -gt 2 ]; then
        echo "At least 2 sequencing technologies were used in this study."
        echo "Check quality bins before running ampliseq."
    fi

done

rm output/*/ena_run_metadata.tsv



# Add parameters file

