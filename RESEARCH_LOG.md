# ALS-CADD research log

## 2026-12-23 — Workspace audit

- Verified the existing `als-transcriptomics` environment under
  `$HOME/miniforge3/envs/` on x86-64 Linux. The host ran Ubuntu 26.04 LTS,
  Conda 26.11.0, R 4.5.3, Bioconductor 3.22.0, and OpenBLAS 0.3.34.
- Verified the R packages used by the smoke test. DESeq2 1.50.2, limma 3.66.0,
  edgeR 4.8.2, GEOquery 2.78.0, clusterProfiler 4.18.4, WGCNA 1.74,
  metafor 5.0-1, and meta 8.5-0. The editor uses VS Code 1.146.0,
  REditorSupport.r 3.6.0, languageserver 0.3.23, and lintr 3.4.0.
- Added `r-languageserver` as a direct dependency in
  [the Conda spec](envs/transcriptomics.yml). All 11 direct specs matched
  installed records. All 354 package URLs and SHA-256 values in the
  [explicit Linux lock](envs/transcriptomics-linux-64.lock) matched Conda's
  installed records exactly. The lock already contained languageserver.
  This check used the existing install. A clean rebuild has yet to be tested.
- Ran [the synthetic smoke test](scripts/smoke-test-transcriptomics.R) with
  `Rscript --vanilla` through Conda. The three differential-expression methods
  recovered the simulated case effect from 120 genes and eight samples
  (seed 42). GEOquery parsed a local synthetic SOFT record, clusterProfiler
  recovered the expected term from a local gene map, WGCNA recovered the
  simulated adjacency pattern, and the REML pooled effects from metafor and
  meta agreed within `1e-6`. The stack imbalance appeared even though the
  assertions passed. A separate sandbox warning from `timedatectl` occurred
  during session reporting.
- Verified both VS Code R settings target the Miniforge environment. The
  REditorSupport server started with the environment's R library and published
  17 informational `lintr` findings through the language-server protocol.
  There were 11 indentation findings and six line-length findings.
- Reviewed [AGENTS.md](AGENTS.md) for scientific and reproducibility guidance.
  The project-local `.conda-envs/` was empty and `.conda-pkgs/` contained
  roughly 24 KiB of cache metadata and empty URL logs. Conda still found the
  Miniforge installation when `CONDA_ENVS_PATH` listed the empty project
  directory first.

## 2026-12-24 — Workspace cleanup and SparseArray investigation

- Added [the Git ignore rules](.gitignore) for local Conda and R artifacts and
  [the lint configuration](.lintr) for four-space R indentation. Wrapped six
  lines in the smoke test without changing its expressions, seed, or
  assertions. Clarified the environment location and cross-study donor
  grouping in AGENTS.md. AGENTS.md now requires an entry in this log after
  every significant task.
- Confirmed that `lintr::lint()` reported zero findings and the REditorSupport
  server published zero diagnostics for the reformatted file. The full
  smoke test passed again with the stack warning visible. The rerun set
  `TZ=Etc/UTC` for deterministic session reporting and produced no
  `timedatectl` warning. The installed environment still matched the explicit
  lock. Git was not initialized, and no GitHub changes, research dataset
  downloads, or software installations were made.

### SparseArray status

- The warning originates in upstream source. A fresh R process reproduced it
  on direct loading of `SparseArray.so`. Disassembly of the installed
  Bioconda build `1.10.10-r45h262fe30_0` showed two unmatched
  `Rf_protect` calls in `R_init_SparseArray`. The same two calls are in the
  upstream initializer at the exact source commit recorded in the installed
  package. The matching initializer is also present in upstream 1.10.8.
  [1.10.10 source](https://github.com/Bioconductor/SparseArray/blob/ae957c5c70aacacb712d2449d9edeab2362c7904/src/R_init_SparseArray.c#L147-L160),
  [1.10.8 source](https://github.com/Bioconductor/SparseArray/blob/c0de8d4bbeaf98fafbdc897c893dd9345c54fc8d/src/R_init_SparseArray.c#L147-L160).
- Compared the cached Bioconda Linux x86-64 package records with the installed
  dependency constraints. Builds `1.10.8-r45h01b2380_0` and
  `1.10.10-r45h262fe30_0` match the installed package constraints. Both
  upstream versions contain the defective initializer. The R 4.5 builds
  of 1.12.2 and 1.12.3 require newer S4Arrays, S4Vectors, BiocGenerics,
  IRanges, MatrixGenerics, and XVector. The locked DelayedArray 0.36.1 also
  constrains SparseArray to the 1.10 series. Bioconductor 3.22 lists
  SparseArray 1.10.10 as its package release.
  [Bioconda index snapshot](https://conda.anaconda.org/bioconda/linux-64/c9324b71971b550fe90309175db0168a5e82720ae1ac426525c3360f51f6b96a.msgpack.zst),
  [Bioconductor 3.22 package record](https://bioconductor.org/packages/3.22/bioc/html/SparseArray.html).
- The upstream issue search found no matching GitHub issue. The maintainer
  recorded this exact imbalance in the 1.12.1 fix commit and corrected a
  regression in 1.12.2. The corrected implementation initializes the shared
  character values from a vector held by the package namespace. The
  Bioconductor 3.24 release notes also document the fix in SparseArray 1.14.0.
  [Issue tracker](https://github.com/Bioconductor/SparseArray/issues),
  [1.12.1 fix](https://github.com/Bioconductor/SparseArray/commit/8c166b4d24aad95a1fcefa30d9ca1322b74f5104),
  [1.12.2 follow-up](https://github.com/Bioconductor/SparseArray/commit/dd96584c2f1284fe00041e392b5bed5749b4e42d),
  [3.24 release notes](https://bioconductor.org/news/bioc_3_24_release/#sparsearray).

### Proposed isolated validation

1. Check for a maintained Bioconductor 3.22 backport. If none is available,
   build a separate Conda artifact from the pinned 1.10.10 source with the
   corrected upstream initialization change, including the 1.12.2 follow-up.
   Give it a distinct build identifier and record the source and artifact
   SHA-256 values, patch provenance, and compiler versions.
2. Recreate the baseline from the explicit lock in a separate named Conda
   environment under `.conda-envs/`, then test the patched artifact there.
   Compare explicit package records and confirm that only the intended build
   changed. Keep the original lock and the working environment as the baseline.
3. With warnings visible, check fresh-process direct library loading and
   namespace loading. Exercise sparse character coercion and round-trip
   conversion before and after garbage collection to cover the 1.12.1
   regression. Run the full synthetic smoke test, project lint, and a
   language-server handshake. Record exit codes, warnings, and output
   comparisons in this log. A residual stack warning or failing assertion
   blocks adoption.
4. Present the test results and candidate lock for approval before modifying
   the working environment. A coordinated Bioconductor upgrade is a separate
   option if a supported backport is impractical.

**Open:** The source defect is confirmed. A replacement has yet to be built
or tested. The working environment and lockfile remain at the audited baseline.

## 2026-12-24 — Maintained Conda replacement assessment

**Recommendation:** Wait for the Bioconda 3.24 builds required by this
workspace, then validate R 4.6 with Bioconductor 3.24 in a separate
environment. Use a custom patch only if waiting would block planned work.

- Bioconductor pairs both 3.23 and 3.24 with R 4.6. SparseArray 1.12.2
  includes the 3.23 fix and regression correction, and the 3.24 release
  documents the fix in SparseArray 1.14.0. The local cached channel metadata
  includes conda-forge R 4.6.2. The public Bioconda index and cached
  linux-64 and noarch records still show BiocVersion 3.22.0 and SparseArray
  1.12.3 as the latest available Bioconda versions checked. The latter
  build is pinned to R 4.5 and S4Arrays 1.12.x. The current DESeq2 and
  GEOquery builds require SummarizedExperiment 1.40.x, whose dependencies
  include DelayedArray 0.36.x. DelayedArray 0.36.x requires SparseArray
  1.10.x. A read-only scan of the cached records found no builds declaring
  R 4.6.2 compatibility for BiocVersion, SparseArray, DESeq2, GEOquery,
  clusterProfiler, WGCNA, or languageserver. These constraints block a
  channel-only replacement for the full workflow today. The Bioconda 3.24 bulk update
  is open and unmerged. No environment solve or runtime validation was run
  for the prospective upgrade.
  [R/Bioconductor release matrix](https://bioconductor.org/about/release-announcements/),
  [SparseArray release fix](https://bioconductor.org/news/bioc_3_24_release/#sparsearray),
  [Bioconda package index](https://conda.anaconda.org/bioconda/),
  [Bioconda 3.24 migration PR](https://github.com/bioconda/bioconda-recipes/pull/72990).
- A maintained backport would be the smallest dependency change if it
  retained the 1.10.x API and the existing R 4.5 dependency constraints.
  The upstream 3.22 branch still reports 1.10.10 with the defective
  initializer, and the package records and issue search did not identify
  a maintained fixed 1.10.x build.
  [3.22 source](https://github.com/Bioconductor/SparseArray/blob/RELEASE_3_22/src/R_init_SparseArray.c#L147-L160),
  [Bioconda package listing](https://anaconda.org/bioconda/bioconductor-sparsearray).

| Option | Dependency and reproducibility impact | Storage and maintenance |
| --- | --- | --- |
| R 4.6 and Bioconductor 3.24 | Coordinated upgrade with a fresh explicit Linux lock from conda-forge and Bioconda. Validate the complete analysis stack after its builds are published. | Largest set of new runtime binaries and cached archives. Lowest ongoing project maintenance once validated. |
| Maintained 3.22 backport | Keep the current stack if a fixed build satisfies the installed constraints. Pin its build and SHA-256 in the candidate lock. | Smallest expected incremental storage with a shared cache. Package maintenance stays with the upstream or channel maintainers. |
| Custom 1.10.10 patch | Keep the current stack and backport both upstream changes. Reproduction requires the pinned source, patch, recipe, build toolchain, and an archived Conda artifact with its checksum. | Small runtime change with extra build and cache space. The project owns the patch, artifact, and rebuilds. |

The existing prefix occupies 2.4 GiB on disk and its 354 cached archives total
0.60 GiB. These figures provide a baseline for planning a side-by-side
upgrade. Actual incremental space depends on the solved package set, cache
reuse, and whether Conda can hard-link shared packages. The new environment
and custom build footprints have yet to be measured.

When the 3.24 packages become available, perform a dry-run solve for
`linux-64` against the full dependency list and inspect the proposed builds
before creating a candidate. Run the sparse initialization and character
round-trip checks, then run the full synthetic analysis with the candidate's
explicit R and Bioconductor version expectations. Compare the seeded
scientific results with the baseline, review any numerical differences, and
check the language-server handshake. Record the candidate lock and results
before asking for approval to change the working environment.

Only the research log changed during this assessment. No packages were
installed and the installed environment still matched the original lock.

## 2026-12-24 — Consolidated Phase 1 critical audit

Consolidated the retrospective audit and independent second-pass review into
[Phase 1 critical audit](docs/PHASE_1_CRITICAL_AUDIT.md). The document records
the prior repository main revision `e753f17bbc90b1ed80d681b063d5a1ff1ae6627e`
and historical integration revision `e408d83`, source-study and repository
references, and the numerical checks previously performed with Python 3.14.4.
It compares the two reviews and records donor and clone structure, shared
controls, GSE283507 feature coverage and export differences, signed gene-level
comparisons, GO contributor intersections, and requirements for the new study.

Verification for this documentation step covered table structure, local
source links, and the working-tree diff. The original scientific analyses
were not rerun. Work remains to resolve the provenance of the restricted
GSE283507 export, cross-accession donor overlap, historical GO inputs and
module mappings, and independent validation of the exploratory signals.
Only ALS-CADD documentation changed. Phase 2 has not begun.

## 2026-12-24 — Phase 1 commit preparation

Reviewed the changes against initial commit `6a98586` using Git 2.53.0.
Generalized exact biopsy ages and sex counts from a published small cohort
while retaining the evidence needed to explain donor and clone dependence.
The documentation retains public accession and sample references. Historical
source links point to a separate checkout, where all 31 distinct relative
file targets resolved during this review.

Inspected the initial tree and the proposed documentation for credential
patterns, direct identifiers, and unexpected files. The proposed tree
contains documentation, code, and environment specifications. No raw
datasets, installed Conda environments, package caches, or editor settings
are included. The largest tracked file is the 52,959-byte Conda lockfile.
This was a repository content review. Scientific analyses were not rerun.
The workspace Git metadata was read-only during the review, so the local
commit was prepared in an isolated Git repository for handoff.
