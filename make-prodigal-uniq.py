#! /usr/bin/env python
import sys
import os
import argparse
import polars as pl
from pathlib import Path


def main():
    p = argparse.ArgumentParser()
    p.add_argument('gtdb_tsvs', nargs='+')
    p.add_argument('--prodigal-dir', default='prodigal/')
    p.add_argument('--fasta-dir', default='fasta/')
    p.add_argument('-o', '--output-file', default='prodigal-list.uniq')
    p.add_argument('--missing-fasta-csv', default='gtdb-missing-fasta.csv')
    args = p.parse_args()

    xx = []
    for tsv in args.gtdb_tsvs:
        df = (pl.scan_csv(tsv, separator='\t', has_header=False,
                          new_columns=['accession', 'tax'])
              .with_columns(
                  accession=pl.col('accession').str.slice(offset=3),
                  species=pl.col("tax").str.split(';').list.last(),
              )
        ).collect()
        xx.append(df)

    df = pl.concat(xx)
    print(f'loaded {len(df)} accessions')
          

    fasta_p = Path(args.fasta_dir)

    xx = []
    for fasta_name in fasta_p.glob('*_genomic.fna.gz'):
        accession = fasta_name.name[:-len('_genomic.fna.gz')]
        xx.append(dict(accession=accession))

    fasta_present_df = pl.DataFrame(xx)
    print(f'loaded {len(fasta_present_df)} FASTA file names')
    
    prodigal_p = Path(args.prodigal_dir)
    xx = []
    for prodigal_name in prodigal_p.glob('*.ffn'):
        accession = prodigal_name.name[:-len('.ffn')]
        xx.append(dict(accession=accession))

    prodigal_present_df = pl.DataFrame(xx)
    print(f'loaded {len(prodigal_present_df)} prodigal file names')

    # find all fastas and tax entries in common
    df2 = df.join(fasta_present_df, on='accession', how='semi')
    print(f'{len(df2)} FASTA and tax entries in common')

    # remove all prodigals already done
    df3 = df2.join(prodigal_present_df, on='accession', how='anti')
    print(f'{len(df3)} prodigal files MISSING')

    print(f'writing to {args.output_file}')
    df3.select(['accession']).write_csv(args.output_file)

    # missing fasta files:
    missing_fasta_df = df.join(fasta_present_df, on='accession', how='anti')
    print(f'{len(missing_fasta_df)} missing FASTA files, based on accessions')
    print(f'writing to {args.missing_fasta_csv}')
    missing_fasta_df.write_csv(args.missing_fasta_csv)
    


if __name__ == '__main__':
    sys.exit(main())
