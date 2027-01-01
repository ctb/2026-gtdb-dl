# This snakefile has two high-level targets:
#
# * first, making all the prodigal outputs for GTDB. This is hard because there
# are ~1m genomes! We do this successively in BATCH_SIZE runs,
# updating prodga-list.uniq periodically.
#
# * second, building the various databases. This just takes a long time.
# suggest ~120 GB, 48 hrs.

wildcard_constraints:
    k="\d+"

# KSIZES to build
KSIZES=[21, 31, 51]

# batch size for making prodigal: snakemake doesn't do well with
# scheduling jobs over ~50,000.
BATCH_SIZE=40_000

import polars as pl

# only load accessions that are in fasta-list.txt but not in
# prodigal-list.uniq.
try:
    prodigal_df = pl.read_csv('prodigal-list.uniq')
except:
    prodigal_df = dict(accession='')
if len(prodigal_df) > BATCH_SIZE:
    prodigal_df = prodigal_df.sample(BATCH_SIZE)

rule make_manysketch_csv:
    input:
        "gtdb-reps-rs232.manysketch.csv",
        "gtdb-genomes-rs232.manysketch.csv",
        "gtdb-cds-rs232.manysketch.csv",
        "gtdb-rs232.lineages.sqldb"

rule make_databases:
    input:
        expand("gtdb-reps-rs232.k{k}.sig.zip", k=KSIZES),
        expand("gtdb-cds-rs232.k{k}.sig.zip", k=KSIZES),
        expand("gtdb-genomes-rs232.k{k}.sig.zip", k=KSIZES),
        expand("gtdb-genomes-rs232.k{k}.species.sig.zip", k=KSIZES),
        expand("gtdb-cds-rs232.k{k}.species.sig.zip", k=KSIZES),
        expand("gtdb-cds-rs232.k{k}.species.singleton.sig.zip", k=KSIZES)

rule make_prodigal:
    input:
        expand("prodigal/{g}.ffn", g=prodigal_df['accession']),

rule make_prodigal_list:
    shell: """
        ./make-prodigal-uniq.py *_taxonomy_r232.tsv.gz -o prodigal-list.uniq \
           --missing-fasta-csv gtdb-missing-fasta.csv
    """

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

rule make_cds_manysketch:
    input:
        "ar53_taxonomy_r232.tsv.gz",
        "bac120_taxonomy_r232.tsv.gz",
    output:
        "gtdb-cds-rs232.manysketch.csv",
    shell: """
        ./tax-to-manysketch.py {input} -o {output}
    """

rule make_genome_manysketch:
    input:
        "ar53_taxonomy_r232.tsv.gz",
        "bac120_taxonomy_r232.tsv.gz",
    output:
        "gtdb-genomes-rs232.manysketch.csv",
    shell: """
        ./tax-to-manysketch.py {input} -o {output} --genomes
    """

rule make_reps_tax:
    input:
        "ar53_metadata_r232.tsv.gz",
        "bac120_metadata_r232.tsv.gz",
    output:
        "gtdb_reps_only_taxonomy.tsv",
    shell: """
         ./make-reps-only-tsv.py
    """

rule make_reps_manysketch:
    input:
        "gtdb_reps_only_taxonomy.tsv",
    output:
        "gtdb-reps-rs232.manysketch.csv",
    shell: """
        ./tax-to-manysketch.py {input} -o {output} --genomes
    """

rule make_lineages_csv:
    input:
        "ar53_metadata_r232.tsv.gz",
        "bac120_metadata_r232.tsv.gz",
    output:
        "gtdb-rs232.lineages.csv"
    shell: """
         ./make-gtdb-lineages.py {input} -o {output}
    """

rule make_lineages_sqldb:
    input:
        "gtdb-rs232.lineages.csv"
    output:
        "gtdb-rs232.lineages.sqldb"
    shell: """
        sourmash tax prepare -t {input} -o {output}
    """

rule build_reps_zip:
    input:
        "gtdb-reps-rs232.manysketch.csv"
    output:
        protected("gtdb-reps-rs232.k{k}.sig.zip")
    threads: 64
    shell: """
        sourmash scripts manysketch {input} -o {output} -p dna,k={wildcards.k} \
           -c {threads}
    """

rule build_cds_zip:
    input:
        "gtdb-cds-rs232.manysketch.csv"
    output:
        protected("gtdb-cds-rs232.k{k}.sig.zip")
    threads: 64
    shell: """
        sourmash scripts manysketch {input} -o {output} -p dna,k={wildcards.k} \
           -c {threads}
    """

rule build_genome_zip:
    input:
        "gtdb-genomes-rs232.manysketch.csv"
    output:
        protected("gtdb-genomes-rs232.k{k}.sig.zip")
    threads: 64
    shell: """
        sourmash scripts manysketch {input} -o {output} -p dna,k={wildcards.k} \
           -c {threads}
    """

rule pangenome_species:
    input:
        db="{prefix}.k{k}.sig.zip",
        tax="gtdb-rs232.lineages.sqldb",
    output:
        protected("{prefix}.k{k}.species.sig.zip")
    threads: 64
    shell: """
        sourmash scripts pangenome_createdb {input.db} -k {wildcards.k} \
             -t {input.tax} -o {output}
    """

rule pangenome_singleton:
    input:
        db="{prefix}.k{k}.species.sig.zip",
    output:
        db=protected("{prefix}.k{k}.species.singleton.sig.zip"),
        stats="{prefix}.k{k}.species.singleton.sig.zip.stats.json",
    threads: 64
    shell: """
        sourmash scripts pangenome_singleton {input.db} -k {wildcards.k} \
             --save-stats={output.stats} -o {output.db}
    """
