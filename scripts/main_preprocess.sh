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
awk -F "\t" 'NR>1 {print $1, $2, $3}' input/studies_links.tsv | xargs -n3 sh -c 'wget -O "biosamples/$2_$1.tsv" "$3"' _


# Download country and location information required by the extract_ena_sample_metadata.py script (run only once)
if [ ! -d "input/geo_info" ]; then
    mkdir input/geo_info
    bash scripts/download_country_and_location_info.sh -o input/geo_info
else
    echo "Country and location information already downloaded in input/geo_info"
fi


# Get the metadata and form subgroups depending on sequencng technology
# After the for loop,we have one output folder per study inside of which are
# sample metadata (.tsv and .json), run metadata (.tsv)
# so 3 files for each projects and subprojects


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
    
    nb_tech=$(cat output/${study}/seq_tech_$project.tsv | wc -l)

    if [[ $nb_tech -gt 1 ]]; then 

        while IFS= read -r line; do
            tech=$(echo $line | tr -d '[:blank:]')
            awk -v tech="$line" -F'\t' '
            NR==1 { print $0 }
            $7 ~ tech { print $0 }' output/$study/ena_run_metadata_${project}.tsv >> "output/$study/ena_run_metadata_$tech.tsv"
        done < output/${study}/seq_tech_$project.tsv
        rm output/$study/ena_run_metadata_${project}.tsv

    elif [[ $nb_tech -eq 1 ]]; then

        seq_tech=$(cat "output/${study}/seq_tech_$project.tsv" | tr -d '[:blank:]')
        mv output/$study/ena_run_metadata_${project}.tsv output/$study/ena_run_metadata_${project}_${seq_tech}.tsv
        echo -e "\t$seq_tech was the only sequencing technology used for the project ${project} in the study ${study}.
        All the samples should have the same quality bins. No subgroup created.
        ena_run_metadata_${project}.tsv renamed to ena_run_metadata_${project}_${seq_tech}.tsv"

    fi

done

# Regroup ena_run_metadata by sequencing technology
#M1: au lieu de séparer les cas avec 1 technologie versus plusieurs, tout traiter comme s'il y en avait plusieurs
#dans ce cas on a automatiquement un fichier par technologie de séquençage dans une étude
#M2: sinon, coller a posteriori les ena_run_metadata qui ont la même techno





#IN a study, regroup runs from different projects that have the same quality bins

#Make the input samplesheets of the jedi workflow
#awk -F'\t' 'NR>1 {print $4} ' output/PRJEB66298/ena_run_metadata.tsv > output/PRJEB66298/samplesheet.csv
for file in output/*/ena_run_metadata_*.tsv; do
  awk 'FNR>1 {print $4}' "$file" > "${file/ena_run_metadata_/samplesheet_}"
done
