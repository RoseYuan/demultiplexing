# Main workflow file
# configfile: "configs/config.yaml"
configfile: "configs/benchmark.yaml"
# configfile: "configs/test.yaml"

include: "scripts/merging/Snakefile"
include: "scripts/demultiplexing/Snakefile"

rule all:
    input:
        rules.merging.input,
        rules.demultiplexing.input
        

