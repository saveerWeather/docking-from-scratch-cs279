# Vina scoring function: reimplementation and analysis

CS279 final project — Saveer Jain (`saveerja`)

## Run

```sh
python generate_paper_results.py
```

Regenerates every number and figure. About five minutes. The pose data it
consumes is included, so nothing upstream needs rebuilding.

```sh
python generate_paper_results.py --quick     # ~1 min, skips the boosting sweep
python generate_paper_results.py --only 7    # one stage, for debugging
```

Results are written to `results/`. Figures are written to `figs/`.

## Data

The structures and pose data live on Hugging Face, not in this archive:

    python fetch_data.py      # ~72 MB, resumable, safe to re-run

`generate_paper_results.py` calls this automatically if the data is missing,
so running it directly also works.

    https://huggingface.co/datasets/saveerjain/docking-from-scratch-cs279

## Requirements

```sh
pip install numpy pandas scikit-learn matplotlib gemmi spyrmsd
```

Python 3.10+. Graphviz (`brew install graphviz`) is used by one figure script;
every other stage runs without it.

## Layout

```
generate_paper_results.py   entry point
src/                        the reimplementation and all analysis code
data/                       prepared structures, ligand templates, code list
results/                    pose data in, computed results out
vendor/                     the AutoDock Vina patch
```

### src/

| file | what it is |
|---|---|
| `scoring.py` | Vina's five interaction terms |
| `atomtypes.py` | X-Score atom typing, hydrophobic and donor/acceptor flags |
| `template.py` | ligand templates from the Chemical Component Dictionary |
| `pose.py` | pose representation and PDB output |
| `analysis.py` | pair construction, folds, accuracy helpers |
| `build_set6.py` | builds the decoy set from the patched Vina's search dump |

The remaining scripts in `src/` are the analysis stages;
`generate_paper_results.py` lists which stage runs which.

## AutoDock Vina

Vina v1.2.7, `https://github.com/ccsb-scripps/AutoDock-Vina`, commit
`8eb40404f4f45608acb3b01427587ac049f27c1f`. Used unmodified as the reference
implementation, and patched to dump the intermediate poses its Monte Carlo
search evaluates. Sampling was not reimplemented, so collecting those
intermediates required modifying Vina.

`vendor/vina-intermediates.patch` adds a hook in `src/lib/monte_carlo.cpp`
after the local optimization and before the Metropolis test, plus a build fix
for Boost 1.69+. No Vina source is vendored. To rebuild:

```sh
git clone https://github.com/ccsb-scripps/AutoDock-Vina.git vina-src
cd vina-src && git checkout 8eb40404f4f45608acb3b01427587ac049f27c1f
git apply /path/to/vendor/vina-intermediates.patch
cd build/mac/release && make -j8 vina        # reports v1.2.7-mod
```

Set `VINA_DUMP_INTERMEDIATES=/path/to/dump.txt` to turn the dump on; unset, the
binary behaves as stock. Then `python src/build_set6.py` rebuilds the pose set
(about nine hours). The filtered result is included here instead.

Everything in `src/` was written for this project. Term definitions and weights
are from Trott & Olson (2010); atom typing follows Wang, Lai & Wang (2002); the
benchmark is the Astex Diverse Set (Hartshorn et al., 2007).
