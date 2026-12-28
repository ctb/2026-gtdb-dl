#! /bin/bash
set -e
set -x

R=232

for k in 51
do

    sourmash scripts pangenome_createdb gtdb-cds-rs${R}.sig.zip -t gtdb-rs${R}.lineages.sqldb -k ${k} -o gtdb-cds-rs${R}.k${k}.species.sig.zip

    mkdir -p singleton
    ../2026-pancoding-core/scripts/remove-multihash-by-sig.py gtdb-cds-rs${R}.k${k}.species.sig.zip -k ${k} -o singleton/
    mv singleton/gtdb-cds-rs${R}.k${k}.species.sig.zip    gtdb-cds-rs${R}.k${k}.species.singleton.sig.zip


done

for k in 21 31 51
do
    sourmash index -F rocksdb gtdb-cds-rs${R}.k${k}.species.singleton.rocksdb gtdb-cds-rs${R}.k${k}.species.singleton.sig.zip -k ${k}
done
