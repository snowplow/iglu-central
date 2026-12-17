#!/bin/bash
set -e

function die() {
    echo "$@" 1>&2 ; exit 1;
}

# Constants
source $GITHUB_WORKSPACE/.github/scripts/constants.sh

# Required artifacts
source $GITHUB_WORKSPACE/.github/scripts/requirements.sh

master="snowplow-hosted-assets"
master_region="eu-west-1"
jsonpath_upload_dir="/4-storage/redshift-storage/jsonpaths/"

declare -a regions=( "ap-northeast-1" "ap-northeast-2" "ap-south-1" "ap-southeast-1" "ap-southeast-2" "ca-central-1" "eu-west-1" "eu-west-2" "eu-central-1" "sa-east-1" "us-east-1" "us-east-2" "us-west-1" "us-west-2" )

# AWS credentials come from the role the workflow assumes (aws-actions/configure-aws-credentials)
aws sts get-caller-identity > /dev/null || die "No AWS credentials: the workflow must assume the upload role first"

for region in "${regions[@]}"
do
    echo "====================================="
    echo "SYNCHRONIZING JSONPATHS TO ${region}"
    echo "-------------------------------------"
    if [ $region == $master_region ]; then
        aws s3 sync jsonpaths/ s3://${master}${jsonpath_upload_dir} --include "*.*" --region=${region}
    else
        aws s3 sync jsonpaths/ s3://${master}-${region}${jsonpath_upload_dir} --include "*.*" --region=${region}
    fi
done

echo "================================"
echo "INSTALLING JSON SCHEMA VALIDATOR"
echo "--------------------------------"

install_igluctl

echo "==========================================="
echo "SYNCHRONIZING SCHEMAS TO Iglu Server mirror"
echo "-------------------------------------------"

java -jar ${IGLUCTL} static push --public $GITHUB_WORKSPACE/schemas/ ${IGLU_SERVER_EU1_MIRROR} ${IGLU_SERVER_EU1_APIKEY} 
java -jar ${IGLUCTL} static push --public $GITHUB_WORKSPACE/schemas/ ${IGLU_SERVER_EU2_MIRROR} ${IGLU_SERVER_EU2_APIKEY} 
