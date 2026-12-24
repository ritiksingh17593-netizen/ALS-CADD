# ALS-CADD

## Scientific standards

- Record each dataset accession, source, access terms, tissue or cell type,
  assay, reference and annotation versions, and sample inclusion criteria.
  Keep raw inputs read-only and protect controlled-access data.
- Check sample identifiers, expression units, case and control coding, and
  design-matrix rank. Document covariates and batch structure before modeling.
  Use raw counts with count-based differential-expression methods.
- Report effect sizes, uncertainty, and multiple-testing adjustment. For
  meta-analysis, harmonize effect direction and report study overlap and
  heterogeneity. Record the gene universe and database release for enrichment.
- Keep the same donor within one ML split. Fit preprocessing and feature
  selection inside training folds. Use study-level holdouts when feasible
  and report how they were defined. Account for donors who appear in more than
  one study when defining holdouts so no donor crosses the training and
  holdout boundary.
- Record structure sources, preparation choices, software versions, docking
  parameters, and seeds. Treat docking scores as prioritization signals and
  describe what experimental evidence would support a binding claim.

## Coding and reproducibility

- Keep Conda specifications and validated lockfiles under `envs/`. The current
  `als-transcriptomics` environment is under `$HOME/miniforge3/envs/`. For new
  project-local named environments, set `CONDA_ENVS_PATH` to the absolute path
  to the workspace's `.conda-envs/` directory. Run scripted scientific commands
  with `conda run --name <environment-name>`. Keep the exact package builds,
  annotation versions, and download sources with the analysis provenance.
- Update `RESEARCH_LOG.md` after each significant task. Record the work,
  relevant inputs and versions, verification results, and open issues.
- Use project-relative paths in configuration and explicit inputs, outputs,
  logs, threads, and memory in Snakemake rules. Record run parameters and seeds.
- Use snake_case and four-space indentation in Python and R. Add Python type
  hints at public interfaces and explicit namespaces for R package calls.
  Keep reusable analysis code in scripts and use notebooks for exploration.
- Validate table schemas and joins. Exercise new workflow steps with small
  synthetic inputs before running cohort-scale jobs.

## Teaching

- Explain the scientific question, the method's assumptions, and what the
  output means. Define statistical terms when they first matter.
- Use a small runnable example for a new concept. Show how to inspect an
  intermediate result and diagnose a likely failure.
- Distinguish exploratory results, validation results, and conclusions.
  Explain methodological choices in terms of the current ALS analysis.
