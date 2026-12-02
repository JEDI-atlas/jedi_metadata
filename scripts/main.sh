#!/usr/bin/env bash


# Script to retrieve the metadata of some studies from the studies IDs and their associated project(s).


# Input:
#Tabulated separated file containing a column of study IDs and a column of project IDs (in that order).
#If there is more than one project in the same study, the study ID must be repeated for each project in it.

# File studies_info.tsv:
#Tabulated separated file containing a column of study IDs, a column of project IDs, a column of manuscripts links and a column of notes.


# Outputs, per study: 
#run_metadata.tsv
#sample_metadata.tsv
#params_ampliseq_g<GROUP_NB>.yaml


############################################################
# Help                                                     
############################################################
Help() {
  # Display Help
  echo "Help for the metadata retrieval pipeline"
  echo -e "\nOptions:\n"
  echo -e "-h        Print this Help.\n"
  echo -e "-i        Optional input file. Default is \"input/studies.tsv\".\n"
}


############################################################
# Usage function
############################################################
Usage() {
  echo -e "Usage:\n sbatch $0 -i \"studies_samplesheet.tsv\"\n"
  echo -e "To print the help section:\n bash $0 -h"
}

#########
#Options#
#########

#Default values
input="input/studies.tsv"

while getopts ":hi:" OPTION
do
    case $OPTION in
    h)
        Help
        Usage
        exit 0
        ;;
    i) # Path to input file
        input=$OPTARG
        ;;
    \?)
        echo "Invalid option: -$OPTARG."
        Usage
        exit 1
        ;;
    :)
        echo "Option -$OPTARG requires an argument."
        Usage
        exit 1
        ;;
    esac
done

###########################################
# Retrieve the metadata
###########################################


#Add the links 
awk -F '\t' -v OFS='\t' '
    NR==1 { print "Study_ID", "Data_accession", "Link"; next}
    {print $1, $2, "https://www.ebi.ac.uk/ena/portal/api/filereport?accession="$2"&result=read_run&format=tsv&fields=sample_accession&limit=0"
    }' ${input} > input/studies_links.tsv


[ ! -d "biosamples" ] && mkdir biosamples

# Make the input samplesheets for metadata retrieval

awk -F '\t' 'NR>1 { print $1 }' ${input} | sort -u | \
while read -r study; do

    if [ ! -f "biosamples/${study}-sample.tsv" ]; then
        
        # Download runs and sample accessions from ENA 
        awk -F '\t' 'NR>1 {print $1, $2, $3}' ./input/studies_links.tsv | \
            xargs -n3 sh -c 'wget -O "biosamples/$1_$2.tsv" "$3"' _ 

        # Regroup the bioprojects for each study and retrieve unique sample accessions
        find ./biosamples/${study}_*.tsv -exec awk 'NR==1 || FNR!=1' {} + | \
            awk -F '\t' 'NR==1 {print "Accession"} NR>1 { print $2 | "sort -u" }' \
            > ./biosamples/${study}-sample.tsv
    else
        echo "${study} sample file already exists."
    fi
done 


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

awk -F '\t' 'NR>1 { print $1 }' ${input} | sort -u | \
while read -r study; do

    echo $study

    [ ! -d "output/${study}" ] && mkdir output/${study}

    # Sample metadata retrieval step
    python3 scripts/extract_ena_sample_metadata.py \
        --input ./biosamples/${study}-sample.tsv \
        --output ./output/${study}/sample_metadata.tsv \
        --reference-dir ./input/geo_info \
        --sample-column "Accession"

    cut --complement -f2 ./output/${study}/sample_metadata.tsv > ./output/${study}/sample_metadata_tmp.tsv
    awk 'BEGIN{FS=OFS="\t"} NR==1 {$1="Accession"} 1' ./output/${study}/sample_metadata_tmp.tsv > ./output/${study}/sample_metadata.tsv
    rm ./output/${study}/sample_metadata_tmp.tsv

    # Run metadata retrieval step
    python3 scripts/extract_ena_run_metadata.py \
        --input ./biosamples/${study}-sample.tsv \
        --output ./output/${study}/run_metadata.tsv \
        --sample-column "Accession"

    # Add column Group to run_metadata.tsv to indicate which seq tech (if more than one)
    #For now, one group per seq tech
    awk -F'\t' 'BEGIN {OFS="\t"} 
        NR==1 {print $0, "Group"; next} 
        !($7 in map) {map[$7] = ++count}
        {print $0, map[$7]}' output/${study}/run_metadata.tsv > ./output/${study}/run_metadata_group.tsv
    
    rm ./output/${study}/run_metadata.tsv
    mv ./output/${study}/run_metadata_group.tsv ./output/${study}/run_metadata.tsv

    # Add parameters files - one per group in each study folder
    nb_group=$(awk -F '\t' 'NR>1 {print $14}' ./output/${study}/run_metadata.tsv | sort -u | wc -l)
    
    if [[ $nb_group -eq 1 ]]; then
        echo "${nb_group} sequencing technology was used for this study."
    else
        echo "${nb_group} sequencing technologies were used for this study."
        echo "Check quality bins and modify parameters files accordingly before running ampliseq."
    fi

    for ((i = 1; i <= nb_group; i++)); do
        cp input/params_ampliseq.yaml output/${study}/params_ampliseq_G${i}.yaml
        echo -e "\n# Sequencing input - Relevant quality bins to write manually\n#binned_quality: " \
        >> output/${study}/params_ampliseq_G${i}.yaml
    done

done
