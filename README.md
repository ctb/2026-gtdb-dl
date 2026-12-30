# 2026-gtdb-dl-rs232

GTDB rs232 processing => prodigal.

All files on farm under `/home/ctbrown/scratch3/2026-gtdb-dl-rs232`.

## 0. Download the GTDB TSVs

You need:
```
ar53_metadata_r232.tsv.gz  bac120_metadata_r232.tsv.gz
ar53_taxonomy_r232.tsv.gz       bac120_taxonomy_r232.tsv.gz
```

## 1. Run `get-acc.py` to split the accessions into batches of ~1000

```
./1-make-batches.py *_metadata_r232.tsv.gz -o batches
```

## 2a. Optionally, link in genomes from prior download

Example command to run in the old directory to link stuff over to new directory:

```
find . -type f | xargs -I {} ln {} ../../2026-gtdb-dl-rs232/fasta/
```

## 2. Use the directsketch plugin to download genomes in batches into `fasta`

```
./2-download-genomes.sh
```

## 3a. Optionally, link in prodigal calls from prior run

Example command to run in the old directory to link stuff over to new directory:

```
find . -type f | xargs -I {} ln {} ../../2026-gtdb-dl-rs232/prodigal/
```

## 3. Make list of needed prodigal files.

This produces `prodigal-list.uniq`, which is used by the Snakefile:

```
./make-prodigal-uniq.py *_taxonomy_r232.tsv.gz
```

## 4. Run `snakemake` to use prodigal to call genes on all genomes

(There's some tricky stuff here to get snakemake to run efficiently on ~1m files.)

## 5. Run `tax-to-manysketch.py` to build a manysketch CSV to sketch everything

```
./tax-to-manysketch.py *_taxonomy_r232.tsv.gz -o gtdb-cds-rs232.manysketch.csv
```

## 6. Build the lineage files if you don't have them.

## 7. Run manysketch to sketch everything

```
sourmash scripts manysketch gtdb-cds-rs232.manysketch.csv \
         -o gtdb-cds-rs232.sig.zip -p dna,k=21,k=31,k=51
```

## 8. Run `pancoding.sh` to create the pangenome CDS, remove multihashes, and create a RocksDB database

```
./pancoding.sh
```

## 9. OPTIONAL: create genome / manysketch

```
./tax-to-manysketch.py *_taxonomy_r232.tsv.gz -o gtdb-genomes-rs232.manysketch.csv --genomes

sourmash scripts manysketch gtdb-genomes-rs232.manysketch.csv -o gtdb-genomes-rs232.sig.zip -p dna,k=21,k=31,k=51

```
