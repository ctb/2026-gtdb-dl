import polars as pl

df = (pl.scan_csv('*_metadata_r232.tsv.gz', separator='\t')
      .filter(pl.col('gtdb_representative') == 't')
).collect()

df2 = df['accession', 'gtdb_taxonomy']
df2.write_csv('gtdb_reps_only_taxonomy.tsv', separator='\t', include_header=False)
