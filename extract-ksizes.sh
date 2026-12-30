#! /bin/bash
set -e
set -x

R=232

for k in 21 31 51
do

    sourmash sig cat gtdb-genomes-rs${R}.sig.zip -k ${k} -o gtdb-genomes-rs${R}.k${k}.sig.zip

done
