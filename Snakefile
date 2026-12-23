# snakemake doesn't do well with scheduling jobs over ~50,000.
BATCH_SIZE=80_000

import polars as pl

# only load accessions that are in fasta-list.txt but not in
# prodigal-list.uniq.
prodigal_df = pl.read_csv('prodigal-list.uniq')
if len(prodigal_df) > BATCH_SIZE:
    prodigal_df = prodigal_df.sample(BATCH_SIZE)

rule all:
    input:
        expand("prodigal/{g}.ffn", g=prodigal_df['accession']),
        
rule prodigal:
    input:
        g="fasta/{g}_genomic.fna.gz",
    output:
        ffn="prodigal/{g}.ffn",
        faa="prodigal/{g}.faa",
    threads: 1
    shell: """
        prodigal -i {input.g} -d {output.ffn} -a {output.faa} -o /dev/null 2> /dev/null
    """
