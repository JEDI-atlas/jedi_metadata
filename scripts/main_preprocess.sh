#!/usr/bin/env bash


# Input: Tabulated separated file containing a column of project IDs and a column of study IDs.
#If there is more than one project in the same study, the study ID must be repeated for each project in it.


# Preparation
[ ! -d "biosamples" ] && mkdir biosamples
[ ! -d "output" ] && mkdir output


# Get all the information available on ena ebi from a list of bioprojects ID
# Add the column Link to download project information then download the files to biosamples folder

awk -F'\t' -v OFS='\t' '
NR==1 { print $0, "Link"; next}
{print $0, "https://www.ebi.ac.uk/ena/portal/api/filereport?accession=" $1 "&result=read_run&format=tsv&fields=all&limit=0"
}' input/studies.tsv > input/studies_links.tsv


# studyID_projectID used to name biosamples files

if [ ! -d "biosamples" ]; then
    awk -F "\t" 'NR>1 {print $1, $2, $3}' input/studies_links.tsv | xargs -n3 sh -c 'wget -O "biosamples/$2_$1.tsv" "$3"' _
fi


# Download country and location information required by the extract_ena_sample_metadata.py script (run only once)

if [ ! -d "input/geo_info" ]; then
    mkdir input/geo_info
    bash scripts/download_country_and_location_info.sh -o input/geo_info
else
    echo "Country and location information already downloaded in input/geo_info"
fi


# Get the metadata and form subgroups depending on sequencing technology
# After the for loop, we have one output folder per study inside of which are
# sample metadata (.tsv and .json), run metadata (.tsv)
# so 3 files for each subprojects
# one subproject corresponds to one sequencing technology


module load python/3.12

for file in biosamples/*.tsv; do

    study=${file#*/} ; study=${study%_*}
    project=${file#*_} ; project=${project%.*}

    [ ! -d "output/${study}" ] && mkdir output/${study}

        # Sample metadata retrieval step
        python scripts/extract_ena_sample_metadata.py --input $file --output output/$study/ena_sample_metadata_${project}.tsv \
            --reference-dir input/geo_info --sample-column "sample_accession"

        # Run metadata retrieval step
        python scripts/extract_ena_run_metadata.py --input $file --output output/$study/ena_run_metadata_${project}.tsv \
            --sample-column "sample_accession"

        # Form subprojects depending on sequencing technology (quality bins)
        awk -F '\t' 'NR>1 {print $7}' output/$study/ena_run_metadata_${project}.tsv | sort | uniq > output/${study}/seq_tech_$project.tsv

        if [ ! -f "output/$study/ena_run_metadata_$tech.tsv" ]; then
            awk -F '\t' 'NR==1 {print $0}' output/$study/ena_run_metadata_${project}.tsv > "output/$study/ena_run_metadata_$tech.tsv"
        fi

        while IFS= read -r line; do
            tech=$(echo $line | tr -d '[:blank:]')
            awk -v tech="$line" -F'\t' '
            $7 ~ tech { print $0 }' output/$study/ena_run_metadata_${project}.tsv >> "output/$study/ena_run_metadata_$tech.tsv"
        done < output/${study}/seq_tech_$project.tsv
            
    rm output/$study/ena_run_metadata_${project}.tsv

done


# Make the input samplesheets of the jedi workflow

for file in output/*/ena_run_metadata_*.tsv; do
  awk 'FNR>1 {print $4}' "$file" > "${file/ena_run_metadata_/samplesheet_}"
done
