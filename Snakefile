include: "scripts/merging/Snakefile"
# include: "scripts/demultiplexing/Snakefile"

rule all:
    input:
        rules.merging.input
        # rules.merging.input,
        # rules.demultiplexing.input
        

