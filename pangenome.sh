#! /bin/bash
set -e
set -x

R=232

for k in 21 31 51
do

    sourmash scripts pangenome_createdb gtdb-genomes-rs${R}.sig.zip -t gtdb-rs${R}.lineages.sqldb -k ${k} -o gtdb-genomes-rs${R}.k${k}.species.sig.zip

done
