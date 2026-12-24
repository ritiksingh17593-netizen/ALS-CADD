packages <- c(
    "BiocVersion", "DESeq2", "limma", "edgeR", "GEOquery",
    "clusterProfiler", "WGCNA", "metafor", "meta"
)
for (package in packages) {
    loadNamespace(package)
    message(package, " ", utils::packageVersion(package))
}
stopifnot(
    getRversion() >= "4.5", getRversion() < "4.6",
    utils::packageVersion("BiocVersion") == "3.22.0"
)
set.seed(42)

# Simulate eight independent samples with a strong case effect in 12 genes.
gene_ids <- sprintf("gene_%03d", seq_len(120))
sample_ids <- sprintf("sample_%02d", seq_len(8))
increased <- seq_len(12)
group <- factor(
    rep(c("control", "case"), each = 4),
    levels = c("control", "case")
)
samples <- data.frame(group = group, row.names = sample_ids)
means <- outer(
    seq(60, 500, length.out = length(gene_ids)),
    rep(1, length(sample_ids))
)
means[increased, group == "case"] <- 4 * means[increased, group == "case"]
counts <- matrix(
    stats::rnbinom(length(means), mu = as.vector(means), size = 20),
    nrow = length(gene_ids), dimnames = list(gene_ids, sample_ids)
)
design <- stats::model.matrix(~ group, data = samples)

deseq_data <- DESeq2::DESeqDataSetFromMatrix(counts, samples, ~ group)
deseq_fit <- DESeq2::DESeq(deseq_data, fitType = "mean", quiet = TRUE)
deseq_result <- DESeq2::results(
    deseq_fit, contrast = c("group", "case", "control")
)

dge <- edgeR::DGEList(counts, group = group)
dge <- edgeR::calcNormFactors(dge)
dge <- edgeR::estimateDisp(dge, design)
edge_fit <- edgeR::glmQLFit(dge, design)
edge_result <- edgeR::glmQLFTest(edge_fit, coef = "groupcase")$table

voom_data <- limma::voom(dge, design)
limma_fit <- limma::eBayes(limma::lmFit(voom_data, design))

stopifnot(
    stats::median(deseq_result$log2FoldChange[increased]) > 1,
    stats::median(edge_result$logFC[increased]) > 1,
    stats::median(limma_fit$coefficients[increased, "groupcase"]) > 1
)
message("DESeq2, edgeR and limma recovered the simulated case effect.")

# Exercise the GEO parser with a local, synthetic SOFT sample.
check_geo <- function() {
    soft_file <- tempfile(fileext = ".soft")
    on.exit(unlink(soft_file))
    writeLines(c(
        "^SAMPLE = GSM000000",
        "!Sample_title = Synthetic smoke test",
        "!Sample_geo_accession = GSM000000",
        "#ID_REF = Synthetic gene identifier",
        "#VALUE = Synthetic expression value",
        "!sample_table_begin",
        "ID_REF\tVALUE",
        "gene_001\t4",
        "gene_002\t8",
        "!sample_table_end"
    ), soft_file)
    geo_sample <- GEOquery::getGEO(filename = soft_file, getGPL = FALSE)
    stopifnot(
        methods::is(geo_sample, "GSM"),
        nrow(GEOquery::Table(geo_sample)) == 2
    )
}
check_geo()

# Use a custom term-to-gene map that needs no online annotation lookup.
term_to_gene <- data.frame(
    term = rep(c("A", "B", "C"), each = 40), gene = gene_ids
)
enrichment <- clusterProfiler::enricher(
    gene_ids[increased], universe = gene_ids, TERM2GENE = term_to_gene
)
stopifnot(as.data.frame(enrichment)$ID[1] == "A")

# Construct an adjacency matrix with two known expression patterns.
latent <- matrix(stats::rnorm(48), ncol = 2)
expression <- latent[, rep(1:2, each = 4)] +
    matrix(stats::rnorm(192, sd = 0.1), ncol = 8)
adjacency <- WGCNA::adjacency(expression, type = "signed", power = 6)
stopifnot(adjacency[1, 2] > 0.8, adjacency[1, 5] < 0.2)
message("GEOquery, clusterProfiler and WGCNA passed the synthetic checks.")

effects <- c(0.3, 0.4, 0.5)
standard_errors <- c(0.12, 0.10, 0.15)
metafor_fit <- metafor::rma(
    yi = effects, sei = standard_errors, method = "REML"
)
meta_fit <- meta::metagen(
    TE = effects, seTE = standard_errors, sm = "MD", method.tau = "REML"
)
stopifnot(abs(as.numeric(metafor_fit$b) - meta_fit$TE.random) < 1e-6)
message("metafor and meta agree on the pooled synthetic effect.")
print(utils::sessionInfo())
