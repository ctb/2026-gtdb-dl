#! /usr/bin/env python
import sys
import argparse
import polars as pl

TAX_FIELDS='superkingdom,phylum,class,order,family,genus,species'.split(',')


def main(args):

    metadata_dfs = []
    for metadata_file in args.metadata_files:
        df = (pl.scan_csv(metadata_file, separator='\t')
              .select(['accession', 'gtdb_representative', 'gtdb_taxonomy'])
              .with_columns(
                  pl.col('gtdb_taxonomy').str.split(';').list.to_struct(fields=TAX_FIELDS).struct.unnest()
              )
              .drop('gtdb_taxonomy')
              .with_columns(
                  accession=pl.col('accession').str.slice(3)
              )
              ).collect()

        metadata_dfs.append(df)

    df = pl.concat(metadata_dfs)

    df.write_csv(args.output)

    if args.reps_csv:
        reps = df.filter(pl.col('gtdb_representative') == 't')
        reps.write_csv(args.reps_csv)


def cmdline(sys_args):
    "Command line entry point w/argparse action."
    p = argparse.ArgumentParser()
    p.add_argument("metadata_files", nargs="+", help="gtdb metadata files")
    p.add_argument("-o", '--output',  help="output lineages csv")
    p.add_argument("-r", '--reps-csv',  help="also output representative lineages csv")
    args = p.parse_args()
    return main(args)

if __name__ == '__main__':
    returncode = cmdline(sys.argv[1:])
    sys.exit(returncode)

