#!/usr/bin/env bash


# Input: Tabulated separated file containing a column of project IDs and a column of study IDs.
#If there is more than one project in the same study, the study ID must be repeated for each project in it.


# Preparation
[ ! -d "biosamples" ] && mkdir biosamples
[ ! -d "input" ] && mkdir input
[ ! -d "output" ] && mkdir output
[ ! -d "tmp" ] && mkdir tmp


# Get all the information available on ena ebi from a list of bioprojects ID
# Add the column Link to download project information then download the files to biosamples folder
awk -F'\t' -v OFS='\t' '
NR==1 { print $0, "Link"; next}
{print $0, "https://www.ebi.ac.uk/ena/portal/api/filereport?accession=" $1 "&result=read_run&format=tsv&fields=all&limit=0"
}' input/studies.tsv > input/studies_links.tsv

awk -F "\t" 'NR>1 {print $1, $3}' input/studies_links.tsv | xargs -n2 sh -c 'wget -O "biosamples/$1.tsv" "$2"' _

rm input/studies.tsv

#Regroup in one file projects from the same study ?


# Download country and location information required by the extract_ena_sample_metadata.py script (run only once)
if [ ! -d "input/geo_info" ]; then
    bash scripts/download_country_and_location_info.sh -o input/geo_info
else
    echo "Country and location information already downloaded in input/geo_info"
fi


# Next steps to automate for every study or project (which?)
module load python

# Sample metadata retrieval step
python scripts/extract_ena_sample_metadata.py --input biosamples/$study.tsv --output output/$study/ena_sample_metadata.tsv \
    --reference-dir input/geo_info --sample-column "sample_accession"

# Run metadata retrieval step
python scripts/extract_ena_run_metadata.py --input biosamples/$study.tsv --output output/$study/ena_run_metadata.tsv \
    --sample-column "sample_accession"

########################
#Example for PRJEB66298
[ ! -d "output/PRJEB66298" ] && mkdir output/PRJEB66298
python scripts/extract_ena_sample_metadata.py --input biosamples/PRJEB66298.tsv --output output/PRJEB66298/ena_sample_metadata.tsv \
    --reference-dir input/geo_info --sample-column "sample_accession"


python scripts/extract_ena_run_metadata.py --input biosamples/PRJEB66298.tsv --output output/PRJEB66298/ena_run_metadata.tsv \
    --sample-column "sample_accession"
########################


# Form subprojects depending on sequencing technology (quality bins)

awk -F '\t' 'NR>1 {print $7}' output/$study/ena_run_metadata.tsv | sort | uniq > tmp/seq_tech.tsv

if [[ $(wc -l tmp/seq_tech.tsv) -gt 1 ]]; then 
    while IFS= read -r line; do
        tech=$(echo $line | tr -d '[:blank:]')
        awk -v tech="$line" -F'\t' '
        NR==1 { print $0 }
        $7 ~ tech { print $0 }' output/$study/ena_run_metadata.tsv > "output/$study/ena_run_metadata_$tech.tsv"
    done < tmp/seq_tech.tsv
else
    echo "$seq_tech was the only sequencing technology used. All the samples should have the same quality bins. No subgroup created"
fi 

rm tmp/seq_tech.tsv
