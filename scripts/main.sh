#!/usr/bin/env bash


# Script to retrieve the metadata of some studies from the studies IDs and their associated project(s).


# Input: input/studies.tsv
#Tabulated separated file containing a column of project IDs and a column of study IDs and a column of manuscripts links (in that order).
#If there is more than one project in the same study, the study ID must be repeated for each project in it.

# Outputs, per study: 
#ena_run_metadata.tsv
#ena_sample_metadata.tsv
#params_ampliseq_g<GROUP_NB>.yaml



###########################################
# Retrieve the metadata
###########################################

# Download the biosamples ID

#Add the links 
awk -F '\t' -v OFS='\t' '
    NR==1 { print "Study_ID", "Data_accession", "Link"; next}
    {print $1, $2, "https://www.ebi.ac.uk/ena/portal/api/filereport?accession="$2"&result=read_run&format=tsv&fields=sample_accession&limit=0"
    }' input/studies.tsv > input/studies_links.tsv

#download runs and samples accession from ena ebi 
if [ ! -d "biosamples" ]; then
    mkdir biosamples
    awk -F '\t' 'NR>1 {print $1, $2, $3}' input/studies_links.tsv | xargs -n3 sh -c 'wget -O "biosamples/$1_$2.tsv" "$3"' _ 
fi



# Make the metadata retrieval input samplesheets

awk -F '\t' 'NR>1 { print $1 }' input/studies.tsv | sort -u | \
while read -r study; do

    echo $study

    # Regroup all the biosamples of all the bioprojects listed for the study - files renamed <studyID>.tsv
    find ./biosamples/${study}_*.tsv -exec awk 'NR==1 || FNR!=1' {} + > ./biosamples/${study}.tsv 

    # Retrieve the unique sample accessions for Taylor's scripts (to avoid duplicated lines)
    awk -F '\t' 'NR==1 {print $2} NR>1 { print $2 | "sort -u" }' biosamples/${study}.tsv > biosamples/${study}-sample.tsv

    #rm biosamples/${study}.tsv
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

awk -F '\t' 'NR>1 { print $1 }' input/studies.tsv | sort -u | \
while read -r study; do

    echo $study

    [ ! -d "output/${study}" ] && mkdir output/${study}

    # Sample metadata retrieval step
    python3 scripts/extract_ena_sample_metadata.py --input biosamples/${study}-sample.tsv \
        --output output/${study}/ena_sample_metadata.tsv \
        --reference-dir input/geo_info --sample-column "sample_accession"

    # Run metadata retrieval step
    python3 scripts/extract_ena_run_metadata.py --input biosamples/${study}-sample.tsv \
        --output output/${study}/ena_run_metadata.tsv \
        --sample-column "sample_accession"

    # Add column Group to ena_run_metadata.tsv to indicate which seq tech (if more than one)
    #For now, one group per seq tech but sometimes more than one seq tech in a group (at some point)
    awk -F'\t' 'BEGIN {OFS="\t"} 
        NR==1 {print $0, "Group"; next} 
        !($7 in map) {map[$7] = ++count}
        {print $0, map[$7]}' output/${study}/ena_run_metadata.tsv > output/${study}/ena_run_metadata_group.tsv
    
    # Add parameters files - one per group in each study folder
    nb_group=$(awk -F '\t' 'NR>1 {print $14}' output/${study}/ena_run_metadata_group.tsv | sort -u | wc -l)
    
    echo "There was/were ${nb_group} sequencing technology/ies used in this study."
    echo "Check quality bins and modify parameters files accordingly before running ampliseq."

    for ((i = 1; i <= nb_group; i++)); do
        cp input/params_ampliseq.yaml output/${study}/params_ampliseq_G${i}.yaml
        echo -e "\n# Sequencing input - Relevant quality bins to write manually\n#binned_quality: " \
        >> output/${study}/params_ampliseq_G${i}.yaml
    done

    rm output/${study}/ena_run_metadata.tsv
    mv output/${study}/ena_run_metadata_group.tsv output/${study}/ena_run_metadata.tsv

done
